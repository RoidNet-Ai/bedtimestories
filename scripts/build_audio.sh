#!/usr/bin/env bash
# Convert narrator WAVs into the bundled audio for the app.
#
#   scripts/build_audio.sh <wav-dir>
#
# Expects <wav-dir>/s01.wav ... and writes
#   assets/stories/audio/s01.ogg   mono Opus 48 kbps (Android, and anything else with Opus)
#   assets/stories/audio/s01.m4a   mono AAC-LC 48 kbps (iOS, which cannot play Ogg)
set -euo pipefail
src="${1:?usage: build_audio.sh <wav-dir>}"
out="$(dirname "$0")/../assets/stories/audio"
mkdir -p "$out"
shopt -s nullglob
for wav in "$src"/*.wav; do
  id="$(basename "$wav" .wav)"
  ffmpeg -hide_banner -loglevel error -y -i "$wav" \
    -ac 1 -ar 24000 -c:a libopus -b:a 48k "$out/$id.ogg"
  ffmpeg -hide_banner -loglevel error -y -i "$wav" \
    -ac 1 -ar 24000 -c:a aac -b:a 48k "$out/$id.m4a"
  printf '%s: %s\n' "$id" "$(du -h "$out/$id.ogg" | cut -f1) opus"
done
