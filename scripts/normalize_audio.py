#!/usr/bin/env python3
"""Bring every narration clip to one loudness and off the ceiling.

The clips were delivered hot: sample peaks up to +3.4 dBFS, which clips on
playback and is what a listener hears as unclear sound. Nothing was flattened
on the way in (flat factor 0.000000 on every file, two samples at the peak), so
the waveform is intact and a gain stage fixes it. No clip needs re-recording.

    scripts/normalize_audio.py            # rewrite every delivery clip in place
    scripts/normalize_audio.py --check    # exit 1 if any clip is still hot

Two-pass loudnorm to -16 LUFS with a -1.5 dBTP ceiling, mono 44.1k, 128 kbps.
The duration is preserved to within a frame, and audio_lengths.json is
regenerated afterwards by scripts/audio_lengths.py.
"""
import json
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIRS = [
    os.path.join(ROOT, "assets", "stories", "audio"),
    os.path.join(ROOT, "narration"),
]

TARGET_I = -16.0
TARGET_TP = -1.5
TARGET_LRA = 11.0

FILTER = ("loudnorm=I={i}:TP={tp}:LRA={lra}")

# loudnorm's own true-peak limiter leaves a few clips a decibel or two over
# when the source is very dynamic, so a hard ceiling follows it. level=false
# keeps the loudness the first stage set.
#
# attack=1 matters as much as the ceiling. alimiter's default 5 ms attack lets
# the first consonant of a hot, tightly compressed render through before it
# clamps: s43 went in at +0.3 dBTP and came out at +1.7 dBTP with limit=0.84
# and a 5 ms attack, and -1.3 dBTP with the same ceiling and attack=1. The
# ceiling then sits at 0.78 rather than 0.84 so the AAC encoder's own overshoot
# still lands under the -1.5 target with room to spare; on s43's source it
# measured -2.0 dBTP at -16.3 LUFS.
CEILING = (",aresample=192000,alimiter=limit=0.78:attack=1:level=false"
           ",aresample=44100")


def clips():
    out = []
    for d in DIRS:
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            if name.endswith(".m4a"):
                out.append(os.path.join(d, name))
    return out


def _run(args):
    p = subprocess.run(args, capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError(p.stderr.strip()[-2000:])
    return p.stderr


def measure(path):
    """Integrated loudness and true peak of the file as it stands."""
    err = _run(["ffmpeg", "-hide_banner", "-nostats", "-i", path,
                "-af", "ebur128=peak=true", "-f", "null", "-"])
    i = re.findall(r"I:\s+(-?\d+\.\d+) LUFS", err)
    tp = re.findall(r"Peak:\s+(-?\d+\.\d+) dBFS", err)
    if not i or not tp:
        raise RuntimeError("could not measure " + path)
    return float(i[-1]), float(tp[-1])


def first_pass(path):
    err = _run(["ffmpeg", "-hide_banner", "-nostats", "-i", path,
                "-af", FILTER.format(i=TARGET_I, tp=TARGET_TP, lra=TARGET_LRA)
                + ":print_format=json", "-f", "null", "-"])
    blob = err[err.rfind("{"):err.rfind("}") + 1]
    return json.loads(blob)


def apply(path, m):
    fd, tmp = tempfile.mkstemp(suffix=".m4a")
    os.close(fd)
    try:
        _run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", path,
              "-af", FILTER.format(i=TARGET_I, tp=TARGET_TP, lra=TARGET_LRA)
              + (":measured_I={input_i}:measured_TP={input_tp}"
                 ":measured_LRA={input_lra}:measured_thresh={input_thresh}"
                 ":offset={target_offset}:linear=true").format(**m) + CEILING,
              "-ar", "44100", "-ac", "1", "-c:a", "aac", "-b:a", "128k", tmp])
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


def main():
    check = "--check" in sys.argv
    files = clips()
    # A chunk keeps one call inside a shell timeout; every file is replaced
    # atomically, so a chunk that stops early leaves the rest untouched.
    for arg in sys.argv[1:]:
        if arg.startswith("--slice="):
            a, b = arg.split("=", 1)[1].split(":")
            files = files[int(a):int(b)]
        if arg.startswith("--files="):
            want = set(arg.split("=", 1)[1].split(","))
            files = [f for f in files if os.path.basename(f)[:-4] in want]
    if not files:
        print("no clips found")
        return 1
    hot = []
    for path in files:
        loud, peak = measure(path)
        name = os.path.basename(path)
        if check:
            if peak > TARGET_TP + 0.5 or abs(loud - TARGET_I) > 1.5:
                hot.append("%s: %.1f LUFS, %.1f dBTP" % (name, loud, peak))
            continue
        before = (loud, peak)
        apply(path, first_pass(path))
        after = measure(path)
        print("%s  %.1f LUFS / %+.1f dBTP  ->  %.1f LUFS / %+.1f dBTP"
              % (name, before[0], before[1], after[0], after[1]))
    if check:
        if hot:
            print("clips outside the target:")
            for line in hot:
                print("  " + line)
            return 1
        print("every clip is at the target")
    return 0


if __name__ == "__main__":
    sys.exit(main())
