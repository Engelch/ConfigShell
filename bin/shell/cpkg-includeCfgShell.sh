#!/usr/bin/env bash

# ConfigShell bashlib provides debug*, err*, error*, errorExit, exitIf*, tempFile, ...
bashLib="/opt/ConfigShell/lib/bashlib.sh"
[ ! -f "$bashLib" ] && 1>&2 echo "bash-library $bashLib not found" && exit 127
# shellcheck source=/opt/ConfigShell/lib/bashlib.sh
source "$bashLib"


set -u 
readonly _appVersion="cpkg-includeCfgShell.sh v0.1.1"
upgradeScriptDir=~/.cpkg.d/upgrade
readonly _app=$(basename "$0")
systemInst=
upgradeScriptFilename=configshell-upgrade.sh

function usage() {
    err SYNOPSIS:
    err4 "$_app" '[-D] [-V]'
    err4 "$_app" '[-h]'
    err4 "$_app" '[-s]   # remove optional s-link for ConfigShell upgrades from ~/.cpkg.d/upgrade'
    err DESCRIPTION
    err4 Install the dot-files of ConfigShell to the current user
    err OPTIONS
    err4 -D := enable debug
    err4 -V := show the version number
    err4 -h := show this help
}

case "${1:-}" in
    -h) usage ; exit 0 ;;
    -V) echo "$_appVersion" ; exit 0 ;;
    -D) debugSet ;;
    -s) systemInst=TRUE ;;
    *)  ;;
esac

if [ ! -d "$upgradeScriptDir" ] ; then
    mkdir -p "$upgradeScriptDir" || errorExit 1 "Cannot create directory "$upgradeScriptDir""
fi

cd "$upgradeScriptDir" || errorExit 2 "Cannot chdir to "$upgradeScriptDir""

if [ -e "$upgradeScriptFilename" ] ; then
    /bin/rm -f "$upgradeScriptFilename" || errorExit 3 "Cannot delete $upgradeScriptFilename"
fi

if [ -z "$systemInst" ] ; then
    ln -sv /opt/ConfigShell/bin/"$upgradeScriptFilename" . || errorExit 4 "Cannot create symlink to /opt/ConfigShell/$upgradeScriptFilename"
else
    echo 'Deleting s-link to from ~/.cpkg.d/ugprade to'" /opt/ConfigShell/bin/$upgradeScriptFilename"
    /bin/rm -f "$upgradeScriptFilename" || errorExit 5 "Cannot delete $upgradeScriptFilename"
fi
