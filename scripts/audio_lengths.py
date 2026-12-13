#!/usr/bin/env python3
"""Write the real length of every narration clip into the story bank.

The shelf used to state a story's band ("5 minutes", "10 minutes") while the
reader stated the clip. They disagreed, so the card now states the length of
the clip that actually plays, and that number is read from the audio here
rather than typed into a file by hand.

    scripts/audio_lengths.py           # rewrite assets/stories/audio_lengths.json
    scripts/audio_lengths.py --check   # exit 1 if the file is stale

A story with no clip gets no entry: the shelf must not promise a length for
something that does not play.
"""
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "stories", "audio_lengths.json")
DIRS = [
    os.path.join(ROOT, "assets", "stories", "audio"),
    os.path.join(ROOT, "narration"),
]


def duration(path):
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "csv=p=0", path],
        capture_output=True, text=True, check=True).stdout.strip()
    return int(round(float(out)))


def collect():
    lengths = {}
    for d in DIRS:
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if not name.endswith(".m4a"):
                continue
            story_id = name[:-4]
            # A bundled clip wins over a downloadable copy of the same story.
            lengths.setdefault(story_id, duration(os.path.join(d, name)))
    return dict(sorted(lengths.items()))


def render(lengths):
    return json.dumps({"seconds": lengths}, indent=2, ensure_ascii=False) + "\n"


def main():
    lengths = collect()
    body = render(lengths)
    if "--check" in sys.argv:
        current = ""
        if os.path.exists(OUT):
            current = open(OUT, encoding="utf-8").read()
        if current != body:
            print("audio_lengths.json is stale; run scripts/audio_lengths.py")
            return 1
        print(f"audio_lengths.json is current ({len(lengths)} clips)")
        return 0
    open(OUT, "w", encoding="utf-8").write(body)
    print(f"wrote {len(lengths)} clip lengths to {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
