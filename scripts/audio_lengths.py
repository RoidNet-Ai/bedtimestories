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

A long story is read in more than one clip, because the speech tool refuses
output over 10 MB. Those arrive as s40_1.m4a, s40_2.m4a and so on, and the
manifest carries both the parts and their sum, so the card states the length of
the whole reading while the player has the pieces it needs.
"""
import json
import os
import re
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


PART = re.compile(r"^(s\d{2})_(\d+)$")


def collect():
    """(total seconds per story, per-part seconds for the split stories)."""
    singles = {}
    parts = {}
    for d in DIRS:
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if not name.endswith(".m4a"):
                continue
            stem = name[:-4]
            path = os.path.join(d, name)
            m = PART.match(stem)
            if m:
                story_id, part = m.group(1), int(m.group(2))
                # A bundled clip wins over a downloadable copy.
                parts.setdefault(story_id, {}).setdefault(part, duration(path))
            else:
                singles.setdefault(stem, duration(path))

    both = sorted(set(singles) & set(parts))
    if both:
        raise SystemExit(
            "these stories have both a whole clip and parts, which is ambiguous: "
            + ", ".join(both))

    totals = dict(singles)
    out_parts = {}
    for story_id, by_part in parts.items():
        numbers = sorted(by_part)
        if numbers != list(range(1, len(numbers) + 1)):
            raise SystemExit(
                f"{story_id}: parts must run 1..{len(numbers)}, found {numbers}")
        out_parts[story_id] = [by_part[n] for n in numbers]
        totals[story_id] = sum(out_parts[story_id])
    return dict(sorted(totals.items())), dict(sorted(out_parts.items()))


def render(lengths, parts):
    body = {"seconds": lengths}
    if parts:
        body["parts"] = parts
    return json.dumps(body, indent=2, ensure_ascii=False) + "\n"


def main():
    lengths, parts = collect()
    body = render(lengths, parts)
    if "--check" in sys.argv:
        current = ""
        if os.path.exists(OUT):
            current = open(OUT, encoding="utf-8").read()
        if current != body:
            print("audio_lengths.json is stale; run scripts/audio_lengths.py")
            return 1
        split = f", {len(parts)} split into parts" if parts else ""
        print(f"audio_lengths.json is current ({len(lengths)} stories{split})")
        return 0
    open(OUT, "w", encoding="utf-8").write(body)
    print(f"wrote {len(lengths)} clip lengths to {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
