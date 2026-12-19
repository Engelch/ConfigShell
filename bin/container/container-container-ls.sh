#!/usr/bin/env bash

# ConfigShell bashlib provides debug*, err*, error*, errorExit, exitIf*, tempFile, ...
bashLib="/opt/ConfigShell/lib/bashlib.sh"
[ ! -f "$bashLib" ] && 1>&2 echo "bash-library $bashLib not found" && exit 127
# shellcheck source=/opt/ConfigShell/lib/bashlib.sh
source "$bashLib"


function usage() {
    err $(basename $0) '[ <<image-name>>...] '
    err
    err list matching or all images.
}

# Listed in order of ASCENDING preference (podman > docker)
which docker &>/dev/null &&
CONTAINER_TOOL=docker
which podman &>/dev/null &&
CONTAINER_TOOL=podman


$CONTAINER_TOOL container ls -a $*
# eof
