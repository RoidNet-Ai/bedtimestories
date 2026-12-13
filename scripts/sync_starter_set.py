#!/usr/bin/env python3
"""Make assets/stories/audio hold exactly the twenty shortest stories.

The rule is "the twenty shortest", not "the twenty we chose once". A re-render
changes a length, and a length change moves the starter set: s55 and s56 came in
shorter than s58 and s39 after the 2026-12-13 re-render, and the test said so.
This copies the current narration clip for each of the twenty and removes
bundled copies that no longer belong, never touching narration/.
"""
import json, os, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUNDLE = os.path.join(ROOT, 'assets', 'stories', 'audio')
secs = json.load(open(os.path.join(ROOT, 'assets', 'stories', 'audio_lengths.json')))['seconds']
want = set(sorted(secs, key=lambda k: secs[k])[:20])

os.makedirs(BUNDLE, exist_ok=True)
for sid in sorted(want):
    src = os.path.join(ROOT, 'narration', '%s.m4a' % sid)
    dst = os.path.join(BUNDLE, '%s.m4a' % sid)
    if not os.path.exists(src):
        raise SystemExit('missing narration clip for bundled story %s' % sid)
    if os.path.exists(dst) and os.path.getsize(dst) == os.path.getsize(src):
        continue
    shutil.copyfile(src, dst)
    print('%s -> bundled (%0.1fs)' % (sid, secs[sid]))

for f in sorted(os.listdir(BUNDLE)):
    sid = f[:-4]
    if f.endswith('.m4a') and sid not in want:
        os.remove(os.path.join(BUNDLE, f))
        print('%s no longer among the twenty shortest; bundled copy removed, '
              'narration copy kept' % sid)
print('starter set: %d stories' % len(want))
