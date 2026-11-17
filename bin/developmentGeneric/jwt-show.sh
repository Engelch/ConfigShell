#!/usr/bin/env bash
# shellcheck disable=SC2155
#
# jwt-show.sh - decode JWTs from files or stdin and show header and payload via jq
#
# NOTE: The signature is NOT verified. This is a viewer, not a validator.

set -u
set -o pipefail

readonly _app=$(basename "$0")
readonly _version='1.1.0'

# Exit codes
readonly EXIT_OK=0
readonly EXIT_USAGE=1
readonly EXIT_PREREQ=2
readonly EXIT_FILE=3

function usage() {
    cat <<EOF
USAGE
    $_app [-r] [<jwt-file> | -] ...
    $_app -h | -V

DESCRIPTION
    Checks that every argument is a readable file containing a JWT and
    prints its header and payload in readable form (parsed by jq).
    Without arguments, or for the argument '-', the JWT is read from
    stdin. Stdin can only be read once per call; a file that is really
    named '-' must be given as './-'.
    Surrounding whitespace and a leading "Bearer " are tolerated.
    Encrypted tokens (JWE, 5 parts) only have their header shown.
    The signature is NOT verified.

OPTIONS
    -r    raw: do not add the human-readable timestamp section
    -h    show this help
    -V    show version

EXIT CODES
    $EXIT_OK  all inputs decoded
    $EXIT_USAGE  usage error
    $EXIT_PREREQ  missing prerequisite (jq, base64)
    $EXIT_FILE  at least one input was not a file or not a valid JWT
EOF
}

function err()   { echo "ERROR:$_app: $*" 1>&2; }
function error() { err "${@:2}"; exit "$1"; }  # error <exitcode> <msg...>

function checkPrerequisites() {
    local cmd
    for cmd in jq base64 tr; do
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

# validate and show one token; $1=token $2=label for messages $3=raw
function showToken() {
    local token=$1 label=$2 raw=$3 dots header payload rest

    token=${token#Bearer}
    [ -n "$token" ] || { err "$label: no input (empty)"; return 1; }
    case $token in
        *[!A-Za-z0-9._-]*) err "$label: not a JWT (unexpected characters)"; return 1 ;;
    esac

    dots=${token//[^.]/}
    IFS=. read -r header payload rest <<< "$token"

    case ${#dots} in
        2)  showPart "$header" 'Header' "$label" || return 1
            showPart "$payload" 'Payload' "$label" || return 1
            [ "$raw" = true ] || showTimestamps "$payload"
            ;;
        4)  showPart "$header" 'Header (JWE, payload is encrypted)' "$label" || return 1
            ;;
        *)  err "$label: not a JWT (expected 3 dot-separated parts, found $(( ${#dots} + 1 )))"
            return 1
            ;;
    esac
}

function showJwtFile() {
    local file=$1 raw=$2

    [ -e "$file" ] || { err "$file: no such file"; return 1; }
    [ -f "$file" ] || { err "$file: not a regular file"; return 1; }
    [ -r "$file" ] || { err "$file: not readable"; return 1; }

    showToken "$(tr -d '[:space:]' < "$file")" "$file" "$raw"
}

_stdinConsumed=false

function showJwtStdin() {
    local raw=$1

    [ "$_stdinConsumed" = false ] || { err "(stdin): stdin can only be read once"; return 1; }
    _stdinConsumed=true
    [ -t 0 ] && echo "$_app: reading JWT from stdin, finish with Ctrl-D" 1>&2

    showToken "$(tr -d '[:space:]')" '(stdin)' "$raw"
}

function main() {
    local raw=false opt file rc=$EXIT_OK

    while getopts ':rhV' opt; do
        case $opt in
            r)  raw=true ;;
            h)  usage; exit $EXIT_OK ;;
            V)  echo "$_app $_version"; exit $EXIT_OK ;;
            \?) usage 1>&2; error $EXIT_USAGE "unknown option: -$OPTARG" ;;
        esac
    done
    shift $(( OPTIND - 1 ))

    checkPrerequisites
    [ $# -ge 1 ] || set -- -    # no arguments: read stdin

    for file in "$@"; do
        if [ "$file" = - ]; then
            [ $# -gt 1 ] && echo '==> (stdin) <=='
            showJwtStdin "$raw" || rc=$EXIT_FILE
        else
            [ $# -gt 1 ] && echo "==> $file <=="
            showJwtFile "$file" "$raw" || rc=$EXIT_FILE
        fi
        [ $# -gt 1 ] && echo
    done
    return $rc
}

main "$@"

# EOF
