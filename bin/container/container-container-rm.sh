#!/usr/bin/env bash

# ConfigShell bashlib provides debug*, err*, error*, errorExit, exitIf*, tempFile, ...
bashLib="/opt/ConfigShell/lib/bashlib.sh"
[ ! -f "$bashLib" ] && 1>&2 echo "bash-library $bashLib not found" && exit 127
# shellcheck source=/opt/ConfigShell/lib/bashlib.sh
source "$bashLib"


function usage() {
    err $(basename $0) '<<image-name>>...'
    err
    err delete matching images. Matching is done by grep.
}

[ -z "$1" ] && errorExit 1 expecting one argument to match container images

# Listed in order of ASCENDING preference (podman > docker)
which docker &>/dev/null &&
CONTAINER_TOOL=docker
which podman &>/dev/null &&
CONTAINER_TOOL=podman

for _image in $* ; do
    $CONTAINER_TOOL container ls -a | grep $_image  | awk '{ print $3 }' | xargs $CONTAINER_TOOL container rm --force
done

# eof
