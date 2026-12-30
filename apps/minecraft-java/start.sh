#!/usr/bin/env bash

set -euo pipefail

mkdir -p /config

# The Mojang EULA must be accepted by the operator. The image does not accept it on the user's behalf.
if [[ "${EULA:-}" != "TRUE" ]]; then
    echo "The Minecraft EULA is not accepted. Set EULA=TRUE to start the server." >&2
    exit 1
fi
echo "eula=true" > /config/eula.txt

# Keep helper caches and temp files in /tmp (writable tmpfs at runtime).
export HOME=/tmp
export TMPDIR=/tmp

cd /config

if [[ "${TYPE:-VANILLA}" == "VANILLA" ]] ; then
  install_args=(install-vanilla)
  [[ "${VERSION:-LATEST}" != "LATEST" ]] && install_args+=("--version=${VERSION}")
elif [[ "${TYPE}" == "PAPER" ]] ; then
  install_args=(install-paper)
  [[ "${VERSION:-LATEST}" != "LATEST" ]] && install_args+=("--version=${VERSION}")
else
  echo "TYPE=${TYPE} is not supported by this image, available are VANILLA and PAPER." >&2
  exit 1
fi

# Download or update the server jar into /config with mc-image-helper (shipped in this image).
install_args+=(--output-directory=/config --results-file=/tmp/install-server.results)
mc-image-helper "${install_args[@]}"

server_jar=$(sed -n 's/^SERVER="\(.*\)"$/\1/p' /tmp/install-server.results)
if [[ -z "${server_jar}" || ! -f "${server_jar}" ]]; then
    echo "mc-image-helper did not produce a server jar in /config." >&2
    exit 1
fi

exec java -Xms"${MEMORY}" -Xmx"${MEMORY}" -jar "${server_jar}" nogui
