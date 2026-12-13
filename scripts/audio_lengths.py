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
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "stories", "audio_lengths.json")
DIRS = [
    os.path.join(ROOT, "assets", "stories", "audio"),
    os.path.join(ROOT, "narration"),
]


def _boxes(buf, start, end):
    """Every ISO base-media box between start and end, as (type, body_start,
    box_end). An m4a is a tree of these, and the duration lives in one."""
    i = start
    while i + 8 <= end:
        size = int.from_bytes(buf[i:i + 4], "big")
        kind = buf[i + 4:i + 8]
        header = 8
        if size == 1:  # 64-bit size follows the type
            size = int.from_bytes(buf[i + 8:i + 16], "big")
            header = 16
        elif size == 0:  # box runs to the end of the file
            size = end - i
        if size < header or i + size > end:
            return
        yield kind, i + header, i + size
        i += size


def duration(path):
    """Length in whole seconds, read from the file's own header.

    Deliberately no ffprobe: the CI runner does not have it, and a check that
    cannot run where it matters is worse than no check.
    """
    with open(path, "rb") as f:
        data = f.read()
    for kind, body, end in _boxes(data, 0, len(data)):
        if kind != b"moov":
            continue
        for inner, body2, _ in _boxes(data, body, end):
            if inner != b"mvhd":
                continue
            if data[body2] == 1:  # version 1: 64-bit times
                timescale = int.from_bytes(data[body2 + 20:body2 + 24], "big")
                length = int.from_bytes(data[body2 + 24:body2 + 32], "big")
            else:  # version 0: 32-bit times
                timescale = int.from_bytes(data[body2 + 12:body2 + 16], "big")
                length = int.from_bytes(data[body2 + 16:body2 + 20], "big")
            if timescale == 0:
                raise ValueError(f"{path}: zero timescale")
            return int(round(length / timescale))
    raise ValueError(f"{path}: no mvhd box")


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
