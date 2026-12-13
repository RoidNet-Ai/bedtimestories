# Narration

## Scope

This instruction governs new stories **from s60 on**. s51 to s59 keep the audio
they shipped with; they are not re-rendered. A library that changes voice once,
deliberately, and then never again is consistent; one that keeps being re-cut
is never consistent.

## The delivery instruction (fixed, library-wide)

Verbatim, the same for every story, with no per-story direction:

> Warm Arabic storyteller for children aged five to nine. One narrator for the
> whole library: unhurried, close, a slight smile, never theatrical, no
> character voices. Clear Modern Standard Arabic.

**Voice: Sulafat** (`tools speak --voice Sulafat`). The narrator is Sulafat
because that is the voice of s01 to s50, the fifty clips the user already heard
and chose. One narrator for the library, and the narrator is Sulafat.

The engine is the same one throughout, so the voice is the only variable that
matters: the same engine with a different voice is a different narrator, and the
library stops sounding like one person. s51 to s59 were rendered with a
different voice (Sadaltager); they keep the audio they shipped with and are not
re-recorded.

The reason: the voice belongs to the library, not to the story. A parent who
buys twenty stories is buying one person reading to their child. Per-story
delivery direction, however good it reads on the page, changes the timbre of
the narrator, and the library stops sounding like one voice. Character register
comes from the words, not from the narrator's throat: if the old man is gentle,
it is because his sentence is gentle.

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
