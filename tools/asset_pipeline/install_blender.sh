#!/usr/bin/env bash
# Fetch the pinned Blender build, verify it and unpack it. Runs on the CI runner only.
# Usage: install_blender.sh <cache-dir> <install-dir>
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/blender.env"
cache="$1"; dest="$2"
file="blender-${BLENDER_VERSION}-linux-x64.tar.xz"
mkdir -p "$cache" "$dest"
if [[ ! -f "$cache/$file" ]]; then
  curl --fail --silent --show-error --location --proto '=https' --retry 3 --max-time 600 \
    -o "$cache/$file.part" "https://download.blender.org/release/Blender${BLENDER_VERSION%.*}/$file"
  mv "$cache/$file.part" "$cache/$file"
fi
# Always verified, including copies restored from the Actions cache.
echo "${BLENDER_SHA256}  $cache/$file" | sha256sum --check --strict
tar -xf "$cache/$file" -C "$dest" --strip-components=1
