# Narration

## The delivery instruction (fixed, library-wide)

Verbatim, the same for every story, with no per-story direction. The canonical
copy is `narration/instruction.txt`, and this is it:

> Warm Arabic storyteller reading a bedtime story to a small child, Modern
> Standard Arabic, slow and calm, soft smile in the voice, gentle pauses
> between sentences, soothing rather than dramatic.

**This sentence was agreed with the owner and it is the narrator.** Change it
and the library sounds like a different person reading, even with the same
voice, even at the same pitch. That is not a theory: it happened on 2026-12-13,
and the record of it is below.

## What happened on 2026-12-13, because it will happen again otherwise

The library was measured because the owner heard two narrators in it. The
measurement found the low voice in s51 to s59 and nothing else: s01 to s50 and
s60 to s66 measured as one voice. That was true and it was not the whole truth.
The owner then picked a voice by ear, sending a thirty-second note, and none of
nine candidate renders of that voice came within the library's own spread of the
note. The candidates were the same voice as the note; what differed was the
instruction. s01 to s50 had been rendered with the sentence above. From s60 on,
a different sentence had been used, written without checking what had been
agreed, and the narrator changed under it.

The proof is a render, not an opinion: the owner's own text, rendered with the
agreed sentence, measures 1.66 from his note on the 24-band log-spectrum
distance, where two clips of one voice in this library sit a median of 2.09
apart. Same voice, same instruction, and it lands where a same-voice pair lands.

So: s51 to s59 were wrong twice, the wrong voice and the wrong instruction, and
s60 to s66 were the right voice with the wrong delivery. Both sets are
re-rendered with the agreed sentence, and the instruction is now recorded on
every clip so the next question is answered by reading a file.

**Every clip records what produced it.** `narration/provenance.json` holds one
entry per clip with the engine, the voice, the delivery instruction and its
hash, the date, and the measured pitch numbers. `scripts/ingest_renders.sh`
refuses to place a clip without `--voice`, `scripts/clip_provenance.py` refuses
to record one without `narration/instruction.txt`, and it prints a warning when
the instruction differs from the one the last clip was rendered with. The test
pins the instruction file to the agreed sentence word for word, so an edit is
caught rather than absorbed.

The reason the instruction is fixed: the voice belongs to the library, not to
the story. A parent who buys twenty stories is buying one person reading to
their child. Per-story delivery direction, however good it reads on the page,
changes the timbre of the narrator, and the library stops sounding like one
voice. Character register comes from the words, not from the narrator's throat:
if the old man is gentle, it is because his sentence is gentle.

A narration script therefore carries the page text, the pause after each page,
and the pronunciation notes. It does not carry mood, register, pace or
character notes.

## Where a clip lives

There is no clip path in `stories.json`. The path is derived from the story id:

**Every story has a clip in `narration/`, always.** The twenty shortest
additionally carry a bundled copy in `assets/stories/audio/`, shipped inside the
app.

- `narration/<id>.m4a` — the downloadable copy, served from the narration host
  and cached under `NarrationConfig.cacheFolder`. Present for every story,
  bundled or not.
- `assets/stories/audio/<id>.m4a` — the bundled copy, for the twenty shortest
  only, enforced by `test/offline_bank_test.dart`.

A bundled story therefore has **two** copies, and that is correct, not a
duplicate to clean up. Bundling is chosen by measured length, and a length
changes when a clip is re-rendered: a story can drop out of the bundled twenty
at any time, and if it had no narration copy it would drop out with nothing to
download and the reader would get a story that does not play. A bundled copy
with no narration copy is the defect. The test checks that every bundled story
has its narration clip and that the two agree on length.

## Ingest

```
scripts/ingest_renders.sh <dir-with-sNN.wav>   # normalise, place, rewrite lengths
python3 scripts/normalize_audio.py --check     # every clip at -16 LUFS / -1.5 dBTP
```

Give the ingest a **fresh empty directory**. The script ingests every `sNN`
file it finds in the directory it is given, so a directory with last week's
renders still in it silently re-encodes last week's stories.

After ingest, the clip is in `narration/` and stays there. If the story is in
the bundled twenty, copy it into `assets/stories/audio/` as well. Never delete
the narration copy of a bundled story.
