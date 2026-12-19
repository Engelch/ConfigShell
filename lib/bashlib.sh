#!/usr/bin/env bash
# vim: set expandtab: ts=3: sw=3
# shellcheck disable=SC2155
#
# TITLE: bashlib.sh
#
# DESCRIPTION: common helper functions, sourced by ConfigShell scripts
#
# CHANGELOG:
#   1.3.0 - all loop/helper variables are local now (exitIfBinariesNotFound clobbered a caller's `file`)
#         - exitIf*NotExisting and exitIfNotLinux return 0 on success (were 1, broke set -e callers)
#         - tempDir works again (template had Y instead of X), tempFile/tempDir handle TMPDIR without
#           trailing slash and unset _app
#         - reverse: no escape codes when stderr is not a terminal, more TERM types, safe with set -u
#         - exitIfDirsNotExisting no longer prints a doubled/empty "$APP:ERROR:" prefix
#   1.2.1 - initial version
#
# LICENSE: MIT todo
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this
# software and associated documentation files (the "Software"), to deal in the Software
# without restriction, including without limitation the rights to use, copy, modify, merge,
# publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons
# to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies
# or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
# INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
# PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
# FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
# ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
#
# DESIGN: must run with bash 3.2 (macOS /bin/bash) and bash 5 (Linux). No declare -g, no
#   associative arrays. Every function keeps its variables local so it never changes caller state.

#########################################################################################
# Skeleton functions, considered RO. v1.3.0

# reverse helps to write a message in reverse mode (only if the output is a terminal)
function reverse() {
  if [ -t 1 ] ; then
    case "${TERM:-}" in
      xterm*|screen*|tmux*|vt100|vt220|rxvt*|alacritty|wezterm|foot*)
        tput smso 2>/dev/null ; echo "$@" ; tput rmso 2>/dev/null ; return 0 ;;
    esac
  fi
  echo "$@"
}

# --- debug: Conditional debugging. All commands begin w/ debug.
export DebugFlag=${DebugFlag:-FALSE}
function debugSet()             { DebugFlag="TRUE"; return 0; }
function debugUnset()           { DebugFlag=; return 0; }
# shellcheck disable=SC2048,SC2086 # $* unquoted on purpose: callers may pass a command as one string
function debugExecIfDebug()     { [ "$DebugFlag" = TRUE ] && $*; return 0; }
function debug()                { [ "$DebugFlag" = TRUE ] && echo 'DEBUG:'"$*" 1>&2 ; return 0; }
function debug4()               { [ "$DebugFlag" = TRUE ] && echo 'DEBUG:    ' "$*" 1>&2 ; return 0; }
function debug8()               { [ "$DebugFlag" = TRUE ] && echo 'DEBUG:        ' "$*" 1>&2 ; return 0; }
function debug12()              { [ "$DebugFlag" = TRUE ] && echo 'DEBUG:            ' "$*" 1>&2 ; return 0; }

# --- Colour lines. It requires either linux echo or zsh built-in echo

function colBold()      { printf '\e[1m'; return 0; }
function colNormal()    { printf '\e[0m'; return 0; }
function colBlink()     { printf '\e[5m'; return 0; }

# --- Exits

# Write an error message to stderr. We cannot use err here as the spaces would be removed.
function error()        { reverse 'ERROR:'"$*" 1>&2;             return 0; }
function error4()       { reverse 'ERROR:    '"$*" 1>&2;         return 0; }
function error8()       { reverse 'ERROR:        '"$*" 1>&2;     return 0; }
function error12()      { reverse 'ERROR:            '"$*" 1>&2; return 0; }

function warning()      { reverse 'WARNING:'"$*" 1>&2;           return 0; }

# errorExit <exitcode> <message...>
function errorExit()    { local _code="$1" ; shift; error "$*" ; exit "$_code"; }
# exitIfErr <command> <exitcode> <message...>: run <command> (no args), exit with <exitcode> if it fails
function exitIfErr()    { local _cmd="$1" _code="$2"; shift 2; "$_cmd" || errorExit "$_code" "App returned $_code $*"; }

function err()          { echo "$*" 1>&2; }                 # just write to stderr
function err4()         { echo '   ' "$*" 1>&2; }           # just write to stderr
function err8()         { echo '       ' "$*" 1>&2; }       # just write to stderr
function err12()        { echo '           ' "$*" 1>&2; }   # just write to stderr

# --- Existence checks (exit codes unchanged: 253 binary, 254 plain file, 255 file, 252 dir)
function exitIfBinariesNotFound()       { local _f; for _f in "$@"; do command -v "$_f" &>/dev/null || errorExit 253 'binary not found: '"$_f"; done; return 0; }
function exitIfPlainFilesNotExisting()  { local _f; for _f in "$@"; do [ -f "$_f" ] || errorExit 254 'plain file not found:'"$_f"; done; return 0; }
function exitIfFilesNotExisting()       { local _f; for _f in "$@"; do [ -e "$_f" ] || errorExit 255 'file not found:'"$_f"; done; return 0; }
function exitIfDirsNotExisting()        { local _d; for _d in "$@"; do [ -d "$_d" ] || errorExit 252 'directory not found:'"$_d"; done; return 0; }

function exitIfNotLinux()               { [ "$(uname)" = Linux ] || errorExit 253 "OS is not Linux, detected $(uname)"; return 0; }

# ownerFile returns the ownername as a string
function ownerFile() {
    [ -e "$1" ] || errorExit 252 "in ownerFile file not found $1"
    case "$(uname)" in
      Darwin|*BSD) stat -f %Su "$1" ;;
      Linux)       stat -c %U  "$1" ;;
      *)           errorExit 251 "ownerFile unsupported OS $(uname)" ;;
    esac
}

# lineExisting <ERE> <file>: return 0 if a line in <file> matches <ERE>, else 1
# EXIT 100, 101, 102
function lineExisting() {
  [ $# != 2 ]   && errorExit 100 "wrong call to lineExisting, args are $#, expected:2"
  [ ! -e "$2" ] && errorExit 101 "file $2 not existing"
  [ ! -r "$2" ] && errorExit 102 "file $2 not readable"
  grep -Eq -- "$1" "$2"
}

# --- Temporary file/directory creation
# -- file creation -- TMP1=$(tempFile); TMP2=$(tempFile) ;;;; trap 'rm -f "$TMP1" "$TMP2"' EXIT
# -- directory creation -- TMPD=$(tempDir) ;;;;;  trap 'rm -fr "$TMPD"' EXIT
#
function tempFile()                     { local _t="${TMPDIR:-/tmp}"; mktemp    "${_t%/}/${_app:-bashlib}.XXXXXXXX"; }
function tempDir()                      { local _t="${TMPDIR:-/tmp}"; mktemp -d "${_t%/}/${_app:-bashlib}.XXXXXXXX"; }

# EOF
