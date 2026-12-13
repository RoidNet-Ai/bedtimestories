#!/usr/bin/env python3
"""Make assets/stories/audio hold the bundled set, re-encoded for delivery.

The bundled copies are copies of the masters in narration/, not a re-encode.
The owner's line is that audio quality is not a number to trade for size, so the
size comes from bundling eight stories instead of twenty, which costs a listener
nothing: the other fifty-eight download on first open and are offline after
that.

The set is the N shortest stories by measured length (default eight: the offline
case is a flight, a car, a night with no wifi, and eight stories cover it; the
rest download on first open). A re-render moves a length, so the set moves with
it, and the test says which way.
"""
import json, os, shutil, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUNDLE = os.path.join(ROOT, 'assets', 'stories', 'audio')
PROV = os.path.join(ROOT, 'narration', 'provenance.json')
COUNT = int(sys.argv[1]) if len(sys.argv) > 1 else 8

secs = json.load(open(os.path.join(ROOT, 'assets', 'stories', 'audio_lengths.json')))['seconds']
want = set(sorted(secs, key=lambda k: secs[k])[:COUNT])
prov = json.load(open(PROV))['clips']

os.makedirs(BUNDLE, exist_ok=True)
for sid in sorted(want):
    src = os.path.join(ROOT, 'narration', '%s.m4a' % sid)
    dst = os.path.join(BUNDLE, '%s.m4a' % sid)
    if not os.path.exists(src):
        raise SystemExit('missing narration clip for bundled story %s' % sid)
    shutil.copyfile(src, dst)
    prov[sid]['bundled'] = {'encode': 'master copy, no re-encode',
                            'bytes': os.path.getsize(dst),
                            'seconds': round(secs[sid], 1)}
    print('%s -> bundled, master copy (%.2f MB)' % (sid, os.path.getsize(dst) / 1048576))

for f in sorted(os.listdir(BUNDLE)):
    sid = f[:-4]
    if f.endswith('.m4a') and sid not in want:
        os.remove(os.path.join(BUNDLE, f))
        print('%s no longer in the bundled set; bundled copy removed, master kept' % sid)

json.dump({'schema': 1, 'clips': prov}, open(PROV, 'w'), ensure_ascii=False, indent=1, sort_keys=True)
total = sum(os.path.getsize(os.path.join(BUNDLE, f)) for f in os.listdir(BUNDLE) if f.endswith('.m4a'))
print('bundled set: %d stories, %.1f MB' % (len(want), total / 1048576))
