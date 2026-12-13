#!/usr/bin/env python3
"""Hold staged stories to the bank's content rules before they are staged.

The night s70 banked, one of its pages met the word floor for the first time.
The bank's own test caught it, correctly, but the catching happened at the last
possible moment: the story was already written, narrated and drawn, so the fix
cost a re-render and a re-bank. A staged story is supposed to be finished work
waiting for its frames, not work waiting for its first check.

This script applies the content rules from test/data_test.dart to every
docs/staging/s*.json, so the same rules run when the story is staged instead of
when it banks:

    scripts/staging_gate.py

It exits 1 and names the story, the page and the count when something is wrong.
An empty staging directory is a pass: there is nothing waiting.

What it cannot check is what the bank's test cannot check either: that the
pictures are right, that the recording matches the text, and that the moon is
one shape per night. Those are looked at by a person, and the gate says so
rather than pretending otherwise.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAGING = os.path.join(ROOT, 'docs', 'staging')
BANK = os.path.join(ROOT, 'assets', 'stories', 'stories.json')

ARABIC = re.compile(r'[\u0600-\u06FF]')
BANDS = {'3-5', '5-7', '7-9'}
THEMES = {
    'animals', 'kindness', 'honesty', 'courage', 'family', 'patience',
    'sharing', 'nature', 'going-to-sleep', 'heritage',
}
PAGE_WORDS = (15, 110)
PAGES = (6, 18)
PROMPTS = (3, 4)
TARGET_WORDS = {5: (200, 480), 10: (400, 800)}
MORAL_WORDS = 16


def words(text):
    return len([w for w in re.split(r'\s+', text or '') if w])


def check(story):
    """Every content rule the bank applies, in the bank's own numbers."""
    bad = []
    sid = story.get('id') or '(no id)'

    pages = story.get('pages') or []
    if not PAGES[0] <= len(pages) <= PAGES[1]:
        bad.append('%s: %d pages, the bank takes %d to %d'
                   % (sid, len(pages), PAGES[0], PAGES[1]))

    for i, page in enumerate(pages, start=1):
        if not (page or '').strip():
            bad.append('%s page %d: empty' % (sid, i))
            continue
        if not ARABIC.search(page):
            bad.append('%s page %d: no Arabic in it' % (sid, i))
        n = words(page)
        if not PAGE_WORDS[0] <= n <= PAGE_WORDS[1]:
            bad.append('%s page %d: %d words, the bank takes %d to %d'
                       % (sid, i, n, PAGE_WORDS[0], PAGE_WORDS[1]))

    prompts_ar = story.get('promptsAr') or []
    prompts_en = story.get('promptsEn') or []
    if not PROMPTS[0] <= len(prompts_ar) <= PROMPTS[1]:
        bad.append('%s: %d prompts, the bank takes %d to %d'
                   % (sid, len(prompts_ar), PROMPTS[0], PROMPTS[1]))
    if len(prompts_en) != len(prompts_ar):
        bad.append('%s: %d English prompts against %d Arabic'
                   % (sid, len(prompts_en), len(prompts_ar)))

    if not (story.get('titleAr') or '').strip():
        bad.append('%s: no Arabic title' % sid)
    if not (story.get('titleEn') or '').strip():
        bad.append('%s: no English title' % sid)

    target = story.get('writingTargetMinutes')
    if target not in TARGET_WORDS:
        bad.append('%s: writing target %r is not 5 or 10' % (sid, target))
    else:
        total = sum(words(p) for p in pages)
        low, high = TARGET_WORDS[target]
        if not low <= total <= high:
            bad.append('%s: %d words in all, a %d-minute story takes %d to %d'
                       % (sid, total, target, low, high))

    if story.get('ageBand') not in BANDS:
        bad.append('%s: age band %r is not one of %s'
                   % (sid, story.get('ageBand'), ', '.join(sorted(BANDS))))
    if story.get('theme') not in THEMES:
        bad.append('%s: theme %r is not one of the bank themes'
                   % (sid, story.get('theme')))

    for key in ('moralAr', 'moralEn'):
        if not (story.get(key) or '').strip():
            bad.append('%s: no %s' % (sid, key))
    if words(story.get('moralAr')) > MORAL_WORDS:
        bad.append('%s: the moral is %d words, it is one line of %d at most'
                   % (sid, words(story.get('moralAr')), MORAL_WORDS))

    if not isinstance(story.get('free'), bool):
        bad.append('%s: free is %r, it has to be true or false'
                   % (sid, story.get('free')))

    return bad


def main():
    bank_ids = set()
    if os.path.exists(BANK):
        with open(BANK, encoding='utf-8') as f:
            bank_ids = {s['id'] for s in json.load(f).get('stories', [])}

    staged = sorted(f for f in os.listdir(STAGING)
                    if f.startswith('s') and f.endswith('.json')) \
        if os.path.isdir(STAGING) else []

    if not staged:
        print('staging: nothing waiting, nothing to check')
        return 0

    bad = []
    seen = {}
    for name in staged:
        path = os.path.join(STAGING, name)
        with open(path, encoding='utf-8') as f:
            story = json.load(f)
        sid = story.get('id') or name[:-5]
        if sid in seen:
            bad.append('%s: the id is staged twice (%s and %s)'
                       % (sid, seen[sid], name))
        seen[sid] = name
        if sid in bank_ids:
            bad.append('%s: already in the bank, so this staging copy is a '
                       'leftover from its landing; delete %s' % (sid, name))
        bad.extend(check(story))

    if bad:
        print('staging gate failed, %d problem%s:' % (len(bad),
                                                      '' if len(bad) == 1 else 's'))
        for line in bad:
            print('  ' + line)
        print()
        print('A staged story is finished work waiting for its pictures. Fix the '
              'text now, while it is still only text: after the narration is '
              'rendered, a text fix costs a re-render.')
        return 1

    print('staging: %d stor%s checked against the bank rules, all pass'
          % (len(staged), 'y' if len(staged) == 1 else 'ies'))
    print('not checkable here, and looked at by a person: the pictures, the '
          'recording against the text, and one moon shape per night')
    return 0


if __name__ == '__main__':
    sys.exit(main())
