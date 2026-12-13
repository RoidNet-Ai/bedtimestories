# Renders parked until their story banks

The masters here are finished renders that cannot go into `narration/` yet,
because a clip in `narration/` must belong to a story in the bank:
`test/audio_lengths_test.dart` requires the manifest and `stories.json` to hold
the same number of entries, and `scripts/audio_lengths.py` rewrites the
manifest from the files it finds.

A render waits here until its four frames pass, then the whole story lands in
one commit:

1. `git mv docs/staging/audio/s68.m4a narration/s68.m4a`
2. `python3 scripts/clip_provenance.py --add s68 --voice Sulafat \
      --engine "tools speak, agreed instruction" --file narration/s68.m4a`
3. `python3 scripts/audio_lengths.py`
4. make the 64k delivery copy in `assets/stories/audio/` and record its
   `bundled` block in the provenance entry, as `scripts/bundle_all_inside.py`
   does for the rest of the library
5. add the story to `assets/stories/stories.json` with its cover and three
   scenes, and delete `docs/staging/s68.json`

Nothing here is re-encoded. These are the masters as they were rendered.
