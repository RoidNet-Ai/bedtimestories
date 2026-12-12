# Narration

One file per story, named after the story id: `s01.ogg`, `s02.ogg`, …

- Voice and style are fixed in `lib/core/config/narration_config.dart`
  (voice: Sulafat, one warm storyteller for the whole catalogue).
- Format: mono Opus, 40-48 kbps, Ogg container, ~1-1.5 MB for a five-minute
  story. Built by `scripts/build_audio.sh` from the WAVs the narrator step
  produces.
- iOS cannot play Ogg/Opus, so the player prefers `sNN.m4a` when a story has
  one and falls back to `sNN.ogg`. Both are produced by the same script.
- Nothing is fetched at runtime: audio is bundled with the app.
