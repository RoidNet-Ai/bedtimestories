# Staging

A story sits here between "written" and "banked": its `sNN.json`, and its
narration render in `audio/` until the four frames pass.

## A staged story meets the bank's rules before it is staged

```
python3 scripts/staging_gate.py
```

The gate applies the same content rules as `test/data_test.dart`: pages between
15 and 110 words, six to eighteen pages, Arabic in every page, three or four
question prompts with an English twin, a band, a theme, one moral line, a
writing target that matches the real word count. It runs on every push in
`.github/workflows/gates.yml`.

This exists because of s70. Its page about the cupboard was eleven words against
a floor of fifteen, and nothing noticed until the night the story banked: by
then it was written, narrated and drawn, so the fix cost a fresh render of the
whole clip and a re-bank. The gate catches that while the story is still only
text.

## Banking

When the frames pass, the story lands in one commit: the render moves from
`audio/` into `narration/`, provenance and the length manifest are recorded, the
64k delivery copy is made, the story joins `assets/stories/stories.json` with its
cover and three scenes, and its `sNN.json` here is deleted.

A staging file whose id is already in the bank is a leftover from its landing,
not a candidate: the gate fails on it and names the file to delete.
