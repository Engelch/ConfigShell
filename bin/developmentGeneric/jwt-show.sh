#!/usr/bin/env bash
# shellcheck disable=SC2155
#
# jwt-show.sh - decode JWTs from files or stdin and show header and payload via jq;
#               optionally verify the signature against a public key or certificate (-p)
#
# NOTE: Without -p the signature is NOT verified.

set -u
set -o pipefail

readonly _app=$(basename "$0")
readonly _version='1.2.0'

# Exit codes
readonly EXIT_OK=0
readonly EXIT_USAGE=1
readonly EXIT_PREREQ=2
readonly EXIT_FILE=3
readonly EXIT_SIGNATURE=4
readonly EXIT_KEY=5

# Return codes of showToken and its callers
readonly RC_INPUT=1
readonly RC_SIGNATURE=2

_stdinConsumed=false
_tmpDir=''      # created only if -p is used, removed on exit
_keyFile=''     # key file as given with -p
_keySource=''   # 'public key' | 'certificate'
_keyType=''     # RSA | EC | EdDSA | unknown
_pubKey=''      # normalised PEM public key inside _tmpDir

function usage() {
    cat <<EOF
USAGE
    $_app [-r] [-p <keyfile>] [<jwt-file> | -] ...
    $_app -h | -V

DESCRIPTION
    Checks that every argument is a readable file containing a JWT and
    prints its header and payload in readable form (parsed by jq).
    Without arguments, or for the argument '-', the JWT is read from
    stdin. Stdin can only be read once per call; a file that is really
    named '-' must be given as './-'.
    Surrounding whitespace and a leading "Bearer " are tolerated.
    Encrypted tokens (JWE, 5 parts) only have their header shown.

OPTIONS
    -p <keyfile>
          verify the signature of every token against this key. The file
          is a public key or an X.509 certificate, PEM or DER.
          Supported algorithms: RS256/384/512, PS256/384/512,
          ES256/384/512, EdDSA. HMAC (HS*) and unsigned tokens are
          reported as not verified.
          Only the signature is checked: neither the claims (exp, nbf,
          iss, aud) nor the certificate itself (validity, chain,
          revocation) are evaluated.
    -r    raw: do not add the human-readable timestamp section
    -h    show this help
    -V    show version

EXIT CODES
    $EXIT_OK  all inputs decoded (and, with -p, all signatures valid)
    $EXIT_USAGE  usage error
    $EXIT_PREREQ  missing prerequisite (jq, base64, openssl for -p)
    $EXIT_FILE  at least one input was not a file or not a valid JWT
    $EXIT_SIGNATURE  -p: at least one signature is invalid or could not be verified
    $EXIT_KEY  -p: key file is not a readable public key or certificate
EOF
}

function err()   { echo "ERROR:$_app: $*" 1>&2; }
function error() { err "${@:2}"; exit "$1"; }  # error <exitcode> <msg...>

function cleanup() { [ -z "$_tmpDir" ] || rm -rf "$_tmpDir"; }
trap cleanup EXIT

function checkPrerequisites() {  # checkPrerequisites <cmd> ...
    local cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || error $EXIT_PREREQ "required command not found: $cmd"
    done
}

# base64url (RFC 4648 §5, unpadded) -> stdout
function b64urlDecode() {
    local s=$1
    s=${s//-/+}
    s=${s//_/\/}
    case $(( ${#s} % 4 )) in
        2) s="$s==" ;;
        3) s="$s=" ;;
        1) return 1 ;;
    esac
    printf '%s' "$s" | base64 --decode 2>/dev/null
}

# decode one token part and pretty-print it; $1=part $2=label $3=file
function showPart() {
    local json
    json=$(b64urlDecode "$1") || { err "$3: $2 is not valid base64url"; return 1; }
    echo "$2:"
    printf '%s' "$json" | jq . 2>/dev/null || { err "$3: $2 is not valid JSON"; return 1; }
}

# show the well-known NumericDate claims as ISO 8601 (UTC)
function showTimestamps() {
    b64urlDecode "$1" | jq '
        (now | floor) as $now
        | to_entries
        | map(select(.key | IN("iat", "nbf", "exp", "auth_time", "updated_at")))
        | map(select(.value | type == "number"))
        | if length == 0 then empty
          else (map({key, value: (.value | floor | todate)}) | from_entries)
               + (if any(.[]; .key == "exp")
                  then {expired: (map(select(.key == "exp"))[0].value < $now)}
                  else {} end)
          end' 2>/dev/null | { read -r first || return 0; echo "Timestamps (UTC):"; echo "$first"; cat; }
}

################################################################################
# signature verification (-p)
################################################################################

# normalise the -p file (public key or certificate, PEM or DER) to a PEM public key
function loadPublicKey() {
    local text
    _keyFile=$1

    [ -f "$_keyFile" ] && [ -r "$_keyFile" ] || error $EXIT_KEY "$_keyFile: not a readable file"
    _tmpDir=$(mktemp -d "${TMPDIR:-/tmp}/$_app.XXXXXX") || error $EXIT_PREREQ 'cannot create a temporary directory'
    _pubKey="$_tmpDir/pub.pem"

    if   openssl pkey -pubin -in "$_keyFile" -out "$_pubKey" 2>/dev/null;              then _keySource='public key'
    elif openssl x509 -in "$_keyFile" -pubkey -noout > "$_pubKey" 2>/dev/null;         then _keySource='certificate'
    elif openssl pkey -pubin -inform DER -in "$_keyFile" -out "$_pubKey" 2>/dev/null;  then _keySource='public key'
    elif openssl x509 -inform DER -in "$_keyFile" -pubkey -noout > "$_pubKey" 2>/dev/null; then _keySource='certificate'
    else error $EXIT_KEY "$_keyFile: neither a public key nor an X.509 certificate (PEM or DER)"
    fi

    text=$(openssl pkey -pubin -in "$_pubKey" -noout -text 2>/dev/null)
    case $text in
        *ED25519*|*ED448*)                   _keyType=EdDSA ;;
        *Modulus*)                           _keyType=RSA ;;
        *'ASN1 OID'*|*'NIST CURVE'*|*pub:*)  _keyType=EC ;;
        *)                                   _keyType=unknown ;;
    esac
}

function derLen() {  # DER length octets for a length < 256
    if [ "$1" -lt 128 ]; then printf '%02x' "$1"; else printf '81%02x' "$1"; fi
}

function derInt() {  # hex of an unsigned big-endian integer -> hex of a DER INTEGER
    local h=$1
    while [ ${#h} -gt 2 ] && [ "${h:0:2}" = 00 ]; do h=${h:2}; done
    case $h in [89a-f]*) h="00$h" ;; esac
    printf '02%s%s' "$(derLen $(( ${#h} / 2 )))" "$h"
}

# JWS stores ECDSA signatures as raw R||S (RFC 7518 §3.4), openssl expects
# a DER ECDSA-Sig-Value; $1=raw signature file $2=expected length in bytes
function ecdsaRawToDer() {
    local hex half body
    hex=$(od -An -v -tx1 "$1" | tr -d ' \n')
    [ ${#hex} -eq $(( $2 * 2 )) ] || return 1
    half=$(( ${#hex} / 2 ))
    body="$(derInt "${hex:0:half}")$(derInt "${hex:half}")"
    # shellcheck disable=SC2059
    printf "$(printf '30%s%s' "$(derLen $(( ${#body} / 2 )))" "$body" | sed 's/../\\x&/g')"
}

function sigResult() {  # sigResult <verdict> <detail>
    echo "Signature: $1 ($2)"
}

# $1=signing input (header.payload as received) $2=signature (base64url) $3=alg
function verifySignature() {
    local signingInput=$1 sigB64=$2 alg=$3 need md len out rc
    local msg="$_tmpDir/msg" sig="$_tmpDir/sig" der="$_tmpDir/sig.der"
    local -a cmd

    # The algorithm family is tied to the type of the supplied key. In particular
    # a public key is never used as an HMAC secret (algorithm confusion attack).
    case $alg in
        RS256|RS384|RS512|PS256|PS384|PS512) need=RSA ;;
        ES256) need=EC; len=64 ;;
        ES384) need=EC; len=96 ;;
        ES512) need=EC; len=132 ;;
        EdDSA) need=EdDSA ;;
        HS256|HS384|HS512)
            sigResult 'NOT VERIFIED' "$alg is an HMAC with a shared secret, it cannot be checked with a public key"
            return 1 ;;
        none|'')
            sigResult 'NOT VERIFIED' "token is unsigned, alg is '${alg:-missing}'"
            return 1 ;;
        *)  sigResult 'NOT VERIFIED' "unsupported algorithm $alg"
            return 1 ;;
    esac
    if [ "$_keyType" != unknown ] && [ "$_keyType" != "$need" ]; then
        sigResult 'NOT VERIFIED' "$alg needs an $need key, but $_keyFile holds an $_keyType key"
        return 1
    fi

    printf '%s' "$signingInput" > "$msg"
    if ! b64urlDecode "$sigB64" > "$sig" || [ ! -s "$sig" ]; then
        sigResult 'INVALID' "$alg, signature part is empty or not valid base64url"
        return 1
    fi

    md="sha${alg:2}"
    case $alg in
        RS*)    cmd=(openssl dgst "-$md" -verify "$_pubKey" -signature "$sig" "$msg") ;;
        PS*)    cmd=(openssl dgst "-$md" -verify "$_pubKey" -sigopt rsa_padding_mode:pss
                     -sigopt rsa_pss_saltlen:-1 -sigopt "rsa_mgf1_md:$md" -signature "$sig" "$msg") ;;
        ES*)    if ! ecdsaRawToDer "$sig" "$len" > "$der"; then
                    sigResult 'INVALID' "$alg, signature does not have the required length of $len bytes"
                    return 1
                fi
                cmd=(openssl dgst "-$md" -verify "$_pubKey" -signature "$der" "$msg") ;;
        EdDSA)  cmd=(openssl pkeyutl -verify -pubin -inkey "$_pubKey" -rawin -in "$msg" -sigfile "$sig") ;;
    esac

    out=$("${cmd[@]}" 2>&1); rc=$?
    if [ $rc -eq 0 ]; then
        sigResult 'VALID' "$alg, $_keySource $_keyFile"
        return 0
    fi
    case $out in
        *[Vv]erification\ [Ff]ailure*)
            sigResult 'INVALID' "$alg, $_keySource $_keyFile" ;;
        *)  sigResult 'NOT VERIFIED' "$alg, openssl failed: $(printf '%s\n' "$out" | head -n 1)" ;;
    esac
    return 1
}

################################################################################
# token handling
################################################################################

# validate and show one token; $1=token $2=label for messages $3=raw
function showToken() {
    local token=$1 label=$2 raw=$3 dots header payload rest alg

    token=${token#Bearer}
    [ -n "$token" ] || { err "$label: no input (empty)"; return $RC_INPUT; }
    case $token in
        *[!A-Za-z0-9._-]*) err "$label: not a JWT (unexpected characters)"; return $RC_INPUT ;;
    esac

    dots=${token//[^.]/}
    IFS=. read -r header payload rest <<< "$token"

    case ${#dots} in
        2)  showPart "$header" 'Header' "$label" || return $RC_INPUT
            showPart "$payload" 'Payload' "$label" || return $RC_INPUT
            [ "$raw" = true ] || showTimestamps "$payload"
            if [ -n "$_pubKey" ]; then
                alg=$(b64urlDecode "$header" | jq -r '.alg | strings' 2>/dev/null)
                verifySignature "$header.$payload" "$rest" "$alg" || return $RC_SIGNATURE
            fi
            ;;
        4)  showPart "$header" 'Header (JWE, payload is encrypted)' "$label" || return $RC_INPUT
            if [ -n "$_pubKey" ]; then
                sigResult 'NOT VERIFIED' 'JWE tokens are encrypted, there is no signature to check'
                return $RC_SIGNATURE
            fi
            ;;
        *)  err "$label: not a JWT (expected 3 dot-separated parts, found $(( ${#dots} + 1 )))"
            return $RC_INPUT
            ;;
    esac
}

function showJwtFile() {
    local file=$1 raw=$2

    [ -e "$file" ] || { err "$file: no such file"; return $RC_INPUT; }
    [ -f "$file" ] || { err "$file: not a regular file"; return $RC_INPUT; }
    [ -r "$file" ] || { err "$file: not readable"; return $RC_INPUT; }

    showToken "$(tr -d '[:space:]' < "$file")" "$file" "$raw"
}

function showJwtStdin() {
    local raw=$1

    [ "$_stdinConsumed" = false ] || { err "(stdin): stdin can only be read once"; return $RC_INPUT; }
    _stdinConsumed=true
    [ -t 0 ] && echo "$_app: reading JWT from stdin, finish with Ctrl-D" 1>&2

    showToken "$(tr -d '[:space:]')" '(stdin)' "$raw"
}

function main() {
    local raw=false keyFile='' opt file inputFailed=false signatureFailed=false

    while getopts ':rp:hV' opt; do
        case $opt in
            r)  raw=true ;;
            p)  keyFile=$OPTARG ;;
            h)  usage; exit $EXIT_OK ;;
            V)  echo "$_app $_version"; exit $EXIT_OK ;;
            :)  usage 1>&2; error $EXIT_USAGE "option -$OPTARG requires an argument" ;;
            \?) usage 1>&2; error $EXIT_USAGE "unknown option: -$OPTARG" ;;
        esac
    done
    shift $(( OPTIND - 1 ))

    checkPrerequisites jq base64 tr
    if [ -n "$keyFile" ]; then
        checkPrerequisites openssl mktemp od sed
        loadPublicKey "$keyFile"
    fi
    [ $# -ge 1 ] || set -- -    # no arguments: read stdin

    for file in "$@"; do
        if [ "$file" = - ]; then
            [ $# -gt 1 ] && echo '==> (stdin) <=='
            showJwtStdin "$raw"
        else
            [ $# -gt 1 ] && echo "==> $file <=="
            showJwtFile "$file" "$raw"
        fi
        case $? in
            0)             ;;
            $RC_SIGNATURE) signatureFailed=true ;;
            *)             inputFailed=true ;;
        esac
        [ $# -gt 1 ] && echo
    done

    [ $inputFailed = false ] || return $EXIT_FILE
    [ $signatureFailed = false ] || return $EXIT_SIGNATURE
    return $EXIT_OK
}

main "$@"

# EOF
