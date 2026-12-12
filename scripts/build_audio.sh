#!/usr/bin/env bash
# Convert narrator audio into the app's delivery format.
#
#   scripts/build_audio.sh <src-dir> [dest-dir]
#
# Reads <src-dir>/s01.wav (or .ogg / .mp3) and writes <dest-dir>/s01.m4a:
# mono AAC-LC 48 kbps, which plays on both iOS and Android, so there is one
# file per story instead of one per platform.
#
# The first ten stories go to assets/stories/audio (bundled). Everything after
# them goes to narration/ at the repo root, which the app downloads from.
set -euo pipefail
src="${1:?usage: build_audio.sh <src-dir> [dest-dir]}"
out="${2:-$(dirname "$0")/../assets/stories/audio}"
mkdir -p "$out"
shopt -s nullglob
for input in "$src"/*.wav "$src"/*.ogg "$src"/*.mp3; do
  id="$(basename "$input")"
  id="${id%.*}"
  ffmpeg -hide_banner -loglevel error -y -i "$input" \
    -ac 1 -c:a aac -b:a 48k "$out/$id.m4a"
  printf '%s: %s\n' "$id" "$(du -h "$out/$id.m4a" | cut -f1)"
done
