#!/usr/bin/env bash

# ConfigShell bashlib provides debug*, err*, error*, errorExit, exitIf*, tempFile, ...
bashLib="/opt/ConfigShell/lib/bashlib.sh"
[ ! -f "$bashLib" ] && 1>&2 echo "bash-library $bashLib not found" && exit 127
# shellcheck source=/opt/ConfigShell/lib/bashlib.sh
source "$bashLib"


###########################

# setDockerCmd
function setDockerCmd() {
   dockerCmd=
   # Listed in order of ASCENDING preference (podman > docker)
   which docker &>/dev/null && dockerCmd=docker
   which podman &>/dev/null && dockerCmd=podman
   [ -z "$dockerCmd" ] && errorExit 10 no docker command found
   debug docker command is set to "$dockerCmd"
}

exitIfBinariesNotFound jq paste
setDockerCmd
$dockerCmd image ls -n -q "$@" | paste -s -d ' ' - | xargs $dockerCmd inspect | \
  jq '.[]|{ Names: .NamesHistory,Architecture: .Architecture, Id: .Id, Created: .Created, Cmd: .Config.Cmd }'

