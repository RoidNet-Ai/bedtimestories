#!/usr/bin/env python3
"""Every story ships inside the app, at 64k AAC, re-encoded from the masters.

The masters in narration/ are the library and are never re-encoded. The copies
in assets/stories/audio/ are the delivery format: same performance, same
duration, smaller file. A duration that moves means something re-rendered the
clip rather than re-encoded it, and this script refuses to ship that quietly.
"""
import json, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUNDLE = os.path.join(ROOT, 'assets', 'stories', 'audio')
PROV = os.path.join(ROOT, 'narration', 'provenance.json')
BITRATE = '64k'
TOLERANCE = 0.05  # seconds

def duration(path):
    out = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                          '-of', 'csv=p=0', path], capture_output=True, text=True).stdout
    return float(out.strip())

prov = json.load(open(PROV))
clips = prov['clips']
os.makedirs(BUNDLE, exist_ok=True)
masters = sorted(f for f in os.listdir(os.path.join(ROOT, 'narration'))
                 if f.endswith('.m4a') and '_' not in f)
moved = []
total_master = total_bundled = 0
for f in masters:
    sid = f[:-4]
    src = os.path.join(ROOT, 'narration', f)
    dst = os.path.join(BUNDLE, f)
    tmp = dst[:-4] + '.new.m4a'
    subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', src,
                    '-c:a', 'aac', '-b:a', BITRATE, '-ac', '1', tmp], check=True)
    d_src, d_dst = duration(src), duration(tmp)
    if abs(d_src - d_dst) > TOLERANCE:
        os.remove(tmp)
        moved.append((sid, d_src, d_dst))
        continue
    os.replace(tmp, dst)
    total_master += os.path.getsize(src)
    total_bundled += os.path.getsize(dst)
    entry = clips.setdefault(sid, {})
    entry['bundled'] = {'codec': 'aac', 'bitrate': BITRATE,
                        'bytes': os.path.getsize(dst), 'seconds': round(d_dst, 3)}
    print('%s %.2f MB -> %.2f MB' % (sid, os.path.getsize(src) / 1048576, os.path.getsize(dst) / 1048576))

json.dump(prov, open(PROV, 'w'), ensure_ascii=False, indent=1, sort_keys=True)
print()
print('clips: %d   masters %.1f MB -> bundled %.1f MB' % (len(masters), total_master / 1048576, total_bundled / 1048576))
if moved:
    print('REFUSED, duration moved more than %.0f ms, something re-rendered them:' % (TOLERANCE * 1000))
    for sid, a, b in moved:
        print('  %s %.3fs -> %.3fs' % (sid, a, b))
    sys.exit(1)
