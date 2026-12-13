#!/usr/bin/env bash
# Convert narrator audio into the app's delivery format.
#
#   scripts/build_audio.sh <src-dir> [dest-dir]
#
# Reads <src-dir>/s01.wav (or .ogg / .mp3 / .m4a) and writes <dest-dir>/s01.m4a:
# mono AAC-LC 128 kbps, which plays on both iOS and Android, so there is one
# file per story instead of one per platform.
#
# The encode normalises: -16 LUFS with a -1.5 dBTP ceiling. Narrator audio
# arrives hot, and the first 37 clips shipped with sample peaks up to +3.4 dBFS
# because this script passed the level straight through. Clipped speech is what
# a listener calls unclear sound, so the gain stage lives here, in the one place
# every clip goes through.
#
# The first ten stories go to assets/stories/audio (bundled). Everything after
# them goes to narration/ at the repo root, which the app downloads from.
set -euo pipefail
src="${1:?usage: build_audio.sh <src-dir> [dest-dir]}"
out="${2:-$(dirname "$0")/../assets/stories/audio}"
mkdir -p "$out"
shopt -s nullglob
for input in "$src"/*.wav "$src"/*.ogg "$src"/*.mp3 "$src"/*.m4a; do
  id="$(basename "$input")"
  id="${id%.*}"
  ffmpeg -hide_banner -loglevel error -y -i "$input" \
    -af "loudnorm=I=-16:TP=-1.5:LRA=11,aresample=192000,alimiter=limit=0.84:level=false,aresample=44100" \
    -ar 44100 -ac 1 -c:a aac -b:a 128k "$out/$id.m4a"
  printf '%s: %s\n' "$id" "$(du -h "$out/$id.m4a" | cut -f1)"
done
