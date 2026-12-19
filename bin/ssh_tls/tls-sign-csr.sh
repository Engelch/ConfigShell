#!/usr/bin/env bash
#
# shellcheck disable=SC2155
#
# RELEASE NOTES / CHANGELOG
# 2.0.0:
# - ECC support
# - Allow creation of key-material only
#
# Author: engel-ch@outlook.com
# License: MIT
#
#########################################################################################
# VARIABLES, CONSTANTS

readonly _app=$(basename "$0")
readonly _appDir=$(dirname "$0")
readonly _absoluteAppDir=$(cd "$_appDir" || errorExit 1 cannot determine absolute path of app_dir; /bin/pwd)
readonly _appVersion="1.1.0" # use semantic versioning
export DebugFlag=${DebugFlag:-FALSE}

# dry run mode, either supposed to be empty or to be echo
declare -g DRY=
# default key-pair length in -g mode
declare -g RSA=4096
# certificate attribute default values
declare -g C=${CSR_KEY_CREATOR_C}
declare -g O=${CSR_KEY_CREATOR_O}
declare -g OU=${CSR_KEY_CREATOR_OU}
declare -g CN=${CSR_KEY_CREATOR_CN}

#########################################################################################

# ConfigShell bashlib provides debug*, err*, error*, errorExit, exitIf*, tempFile, ...
bashLib="/opt/ConfigShell/lib/bashlib.sh"
[ ! -f "$bashLib" ] && 1>&2 echo "bash-library $bashLib not found" && exit 127
# shellcheck source=/opt/ConfigShell/lib/bashlib.sh
source "$bashLib"


# application-specific functions  ===============================================================================

function usage()
{
    err DESCRIPTION
    err4 "$_app" allows to self-sign a CA key
    err
    err4 Using the -k option, keys can be created without a CSR.
    err
    err SYNOPSIS
    err4 "$_app" '[-D] [-d days] [-s] -c ca-basefilename [<<csr-file>> ...]'
    err
    err4 \# help
    err4 "$_app" '-h'
    err4 "$_app" '-V'
    err
    err VERSION
    err4 $_appVersion
    err
    err OPTIONS
    err4 '-d days           ::= default 365 days until expiry'
    err4 '-c ca-baseanme    ::= filename of the CA certificate'
    err4 '-s                ::= create server certificate'
    err4 '-D                ::= enable debug output'
    err4 '-h                ::= show usage message and exit with exit code 1'
    err4 '-V                ::= get the app version and exit 2'
}

# exit 1, 2
function parseCLI() {
    while getopts "DVc:d:hs" options; do         # Loop: Get the next option;
        case "${options}" in                    # TIMES=${OPTARG}
            D)  debugSet
                ;;
            V)  err "$_appVersion"
                exit 2
                ;;
            c)  cabase=$OPTARG
                ;;
            d)  days=$OPTARG
                ;;
            h)  usage
                exit 1
                ;;
            s)  serverCert="-extensions server_cert"
                ;;
            *)  err Help with "$_app" -h
                exit 2  # Exit abnormally.
                ;;
        esac
    done
}

function main() {
    declare -g serverCert=
    exitIfBinariesNotFound pwd basename dirname mktemp openssl
    parseCLI "$@"
    shift $(( OPTIND - 1 ))  # not working inside parseCLI
    debug args are "$*"
    args="$@"
    [ $# = 0  ] && args=-

    # subject=$(createSubjectStringC_O_OU_CN "$C" "$O" "$OU" "$CN")

    [ -z "$cabase" ] && errorExit 10 CA basename not set
    exitIfPlainFilesNotExisting "$cabase".key "$cabase".crt
    for arg in "$args" ; do
        debug openssl x509 -req \
            -CA "$cabase".crt -CAkey "$cabase".key "$serverCert" -CAcreateserial \
            -days "${days:-365}" -sha256 -extensions v3_ca \
            -in "$(basename $arg .csr).csr" -out "$(basename $arg .csr).crt"
        # openssl x509 -req \
        #     -CA "$cabase".crt -CAkey "$cabase".key  -CAcreateserial \
        #     -days "${days:-365}" -sha256 -extensions v3_ca \
        #     -in "$(basename $arg .csr).csr" -out "$(basename $arg .csr).crt"
        if [ -z "$serverCert" ] ; then
            openssl x509 -req \
                -CA "$cabase".crt -CAkey "$cabase".key -CAcreateserial \
                -days "${days:-365}" -sha256 \
                -in "$(basename $arg .csr).csr" -out "$(basename $arg .csr).crt"
        else
            openssl x509 -req \
                -CA "$cabase".crt -CAkey "$cabase".key -CAcreateserial "${serverCert:-}" \
                -days "${days:-365}" -sha256 \
                -in "$(basename $arg .csr).csr" -out "$(basename $arg .csr).crt"
        fi
    done
}

main "$@"

# EOF
