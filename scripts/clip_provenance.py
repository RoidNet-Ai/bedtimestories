#!/usr/bin/env python3
"""Record what produced each narration clip, and measure what can be measured.

The question "which voice is this?" came up on 2026-12-13 and the repo could not
answer it: the clips carry no metadata and the docs carried a belief. This file
is the answer for next time. Every clip gets an entry naming the engine and the
voice, written at ingest time by the thing that ingested it, plus the measured
numbers that identify the voice from the audio alone.

    scripts/clip_provenance.py --measure-all
    scripts/clip_provenance.py --add s67 --voice Sulafat --engine "tools speak"

A clip with no voice recorded is a defect, not an unknown: ingest refuses to
place a clip without a voice, and the test fails if one appears without an
entry.
"""
import argparse, hashlib, json, subprocess, os, sys, datetime
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROV = os.path.join(ROOT, 'narration', 'provenance.json')
LENGTHS = os.path.join(ROOT, 'assets', 'stories', 'audio_lengths.json')
# The delivery instruction is what makes sixty-five clips one narrator. On
# 2026-12-13 the voice was blamed for what the instruction had done, so the
# instruction is now a file, recorded on every clip, and changing it is loud.
INSTRUCTION = os.path.join(ROOT, 'narration', 'instruction.txt')


def instruction():
    if not os.path.exists(INSTRUCTION):
        sys.exit('refusing: narration/instruction.txt is missing. A clip with '
                 'no instruction recorded is a defect, not an unknown.')
    text = open(INSTRUCTION, encoding='utf-8').read().strip()
    if not text:
        sys.exit('refusing: narration/instruction.txt is empty.')
    return text

def decode(path, sr):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le',
                          '-ac', '1', '-ar', str(sr), '-'], capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32)

def measure(path):
    """Median f0 (octave-safe autocorrelation), share of frames above 165 Hz,
    and the share of spectral energy below 150 Hz. Enough to tell a low voice
    from a high one without listening."""
    sr = 8000
    x = decode(path, sr)
    N = H = 512
    n = (len(x) - N) // H
    if n < 10:
        return {}
    fr = np.lib.stride_tricks.sliding_window_view(x, N)[::H][:n]
    fr = fr - fr.mean(1, keepdims=True)
    e = np.sqrt((fr ** 2).mean(1))
    keep = fr[e > np.percentile(e, 60)]
    lmin, lmax = int(sr / 400), int(sr / 70)
    ac = np.zeros((len(keep), lmax + 1), dtype=np.float32)
    for lag in range(lmin, lmax + 1):
        a, b = keep[:, :-lag], keep[:, lag:]
        ac[:, lag] = (a * b).sum(1) / (np.sqrt((a * a).sum(1) * (b * b).sum(1)) + 1e-9)
    sub = ac[:, lmin:]
    mx = sub.max(1)
    lags = [lmin + int(np.argmax(row >= 0.90 * m)) for row, m in zip(sub, mx) if m >= 0.45]
    f0 = sr / np.array(lags) if lags else np.array([])
    sr2 = 16000
    y = decode(path, sr2)
    M = 1024
    k = (len(y) - M) // M
    fy = np.lib.stride_tricks.sliding_window_view(y, M)[::M][:k]
    fy = fy - fy.mean(1, keepdims=True)
    ey = np.sqrt((fy ** 2).mean(1))
    fy = fy[ey > np.percentile(ey, 60)]
    S = np.abs(np.fft.rfft(fy * np.hanning(M), axis=1)) ** 2
    f = np.fft.rfftfreq(M, 1 / sr2)
    lf = float(np.median(S[:, f < 150].sum(1) / (S.sum(1) + 1e-12)))
    return {
        'median_f0_hz': round(float(np.median(f0)), 1) if len(f0) else None,
        'frames_above_165hz': round(float((f0 > 165).mean()), 3) if len(f0) else None,
        'energy_below_150hz': round(lf, 3),
    }

def load():
    if os.path.exists(PROV):
        return json.load(open(PROV))
    return {'schema': 1, 'clips': {}}

def save(d):
    json.dump(d, open(PROV, 'w'), ensure_ascii=False, indent=1, sort_keys=True)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--measure-all', action='store_true')
    ap.add_argument('--add')
    ap.add_argument('--voice')
    ap.add_argument('--engine', default='unrecorded')
    ap.add_argument('--file')
    a = ap.parse_args()
    d = load()
    today = datetime.date.today().isoformat()
    if a.measure_all:
        secs = json.load(open(LENGTHS))['seconds']
        for sid in sorted(secs):
            path = os.path.join(ROOT, 'narration', '%s.m4a' % sid)
            if not os.path.exists(path):
                path = os.path.join(ROOT, 'assets', 'stories', 'audio', '%s.m4a' % sid)
            if not os.path.exists(path):
                # A long story arrives in parts: s40_1, s40_2 and so on. Measure
                # the longest part, which is the best sample of the voice.
                parts = [os.path.join(ROOT, 'narration', f) for f in
                         sorted(os.listdir(os.path.join(ROOT, 'narration')))
                         if f.startswith(sid + '_') and f.endswith('.m4a')]
                if parts:
                    path = max(parts, key=os.path.getsize)
            entry = d['clips'].get(sid, {})
            entry.setdefault('voice', 'unrecorded')
            entry.setdefault('engine', 'unrecorded')
            entry.setdefault('note', 'ingested before provenance existed; voice and engine never recorded')
            entry['measured'] = measure(path)
            entry['measured_on'] = today
            d['clips'][sid] = entry
        save(d)
        print('measured %d clips' % len(d['clips']))
        return
    if a.add:
        if not a.voice:
            sys.exit('refusing: --add needs --voice. A clip with no voice recorded is a defect.')
        path = a.file or os.path.join(ROOT, 'narration', '%s.m4a' % a.add)
        ins = instruction()
        sha = hashlib.sha256(ins.encode('utf-8')).hexdigest()
        previous = sorted(((sid, e['instruction_sha256']) for sid, e in d['clips'].items()
                           if e.get('instruction_sha256')))
        if previous and previous[-1][1] != sha:
            print('WARNING: this instruction differs from the one %s was rendered '
                  'with. A different instruction is a different narrator; if that '
                  'is deliberate, the whole library moves, not one clip.'
                  % previous[-1][0])
        d['clips'][a.add] = {'voice': a.voice, 'engine': a.engine,
                             'instruction': ins, 'instruction_sha256': sha,
                             'measured': measure(path), 'measured_on': today}
        save(d)
        print('%s recorded: voice %s, engine %s, instruction %s'
              % (a.add, a.voice, a.engine, sha[:12]))
        return
    ap.print_help()

if __name__ == '__main__':
    main()
