#!/usr/bin/env bash
# Take re-rendered narration from a folder and put it in the app.
#
#   scripts/ingest_renders.sh <dir-with-sNN.m4a> [--dry-run]
#
# The renders arrive as m4a (or wav/ogg/mp3) named s21.m4a, s22.m4a and so on.
# This does the whole handover in one step: normalise to -16 LUFS with a
# -1.5 dBTP ceiling at 128 kbps, put each file where the app expects it, record
# the voice and the delivery instruction on it, rewrite the length manifest from
# the files, and prove every clip sits on the target.
#
# Nothing is guessed: a file with no story id, or a story with no clip, is
# reported rather than skipped quietly.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
src="${1:?usage: ingest_renders.sh <dir-with-sNN.m4a> [--dry-run]}"
dry=0; normalise=1; voice=""; engine="unrecorded"
for arg in "${@:2}"; do
  case "$arg" in
    --voice=*) voice="${arg#--voice=}" ;;
    --engine=*) engine="${arg#--engine=}" ;;
    --dry-run) dry=1 ;;
    # A render that arrives already normalised is copied, not re-encoded: a
    # second lossy generation buys nothing and costs quality.
    --no-normalise) normalise=0 ;;
  esac
done
[ -d "$src" ] || { echo "no such folder: $src"; exit 1; }
# A clip with no voice recorded is a defect, not an unknown: the question "which
# voice is this?" came up once and the library could not answer it.
[ -n "$voice" ] || { echo "refusing: pass --voice=<name>, the voice that rendered these clips"; exit 1; }
# The delivery instruction is recorded on every clip, because on 2026-12-13 the
# voice was blamed for what the instruction had done. Fail before touching
# anything, not halfway through a batch.
[ -s "$here/narration/instruction.txt" ] || { echo "refusing: narration/instruction.txt is missing or empty"; exit 1; }

shopt -s nullglob
# s40.wav is a whole story in one clip; s40_1.wav and s40_2.wav are the parts of
# one, which is how a long story arrives: the speech tool refuses output over
# 10 MB, so it is rendered in pieces and played as one reading.
files=("$src"/s[0-9][0-9].m4a "$src"/s[0-9][0-9].wav "$src"/s[0-9][0-9].ogg "$src"/s[0-9][0-9].mp3 \
       "$src"/s[0-9][0-9]_[0-9].m4a "$src"/s[0-9][0-9]_[0-9].wav "$src"/s[0-9][0-9]_[0-9].ogg "$src"/s[0-9][0-9]_[0-9].mp3)
[ ${#files[@]} -gt 0 ] || { echo "no sNN audio in $src"; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

for input in "${files[@]}"; do
  id="$(basename "$input")"
  id="${id%.*}"
  # The story number decides bundling, whether or not this is one part of many.
  n="${id#s}"
  n="${n%%_*}"
  n=$((10#$n))
  if [ "$n" -le 10 ]; then
    out="$here/assets/stories/audio/$id.m4a"
  else
    out="$here/narration/$id.m4a"
  fi
  if [ "$normalise" = "1" ]; then
    # The same chain the build script uses, so a render that arrives hot or
    # quiet lands on the same target as everything already shipped.
    ffmpeg -hide_banner -loglevel error -y -i "$input" \
      -af "loudnorm=I=-16:TP=-1.5:LRA=11,aresample=192000,alimiter=limit=0.78:attack=1:level=false,aresample=44100" \
      -ar 44100 -ac 1 -c:a aac -b:a 128k "$tmp/$id.m4a"
  else
    cp "$input" "$tmp/$id.m4a"
  fi
  if [ "$dry" = "1" ]; then
    printf '%s would land at %s\n' "$id" "${out#$here/}"
  else
    mv "$tmp/$id.m4a" "$out"
    python3 "$here/scripts/clip_provenance.py" --add "$id" --voice "$voice" --engine "$engine" --file "$out" >/dev/null
    printf '%s -> %s  (voice %s)\n' "$id" "${out#$here/}" "$voice"
  fi
done

if [ "$dry" = "1" ]; then
  echo "dry run: nothing written"
  exit 0
fi

python3 "$here/scripts/audio_lengths.py"
python3 "$here/scripts/normalize_audio.py" --check
echo "ingested ${#files[@]} clips"
