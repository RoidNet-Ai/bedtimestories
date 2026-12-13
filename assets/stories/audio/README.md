# Narration

One file per story, named after the story id: `s01.m4a`, `s02.m4a`, …

- Voice and style are fixed in `lib/core/config/narration_config.dart`
  (voice: Sulafat, one warm storyteller for the whole catalogue).
- Format: AAC, mono, m4a container, byte-identical to the master in `narration/`.
  Nothing here is re-encoded for size: audio quality is not traded. It plays on both iOS and Android,
  so one file serves both platforms and there is no Ogg twin to ship.
- The **eight shortest stories** are bundled here, so a parent has a real
  library before anything is downloaded. The rule is by measured length, not by
  number: the eight with the smallest `seconds` in `audio_lengths.json`. Every
  other story is fetched once, the first time it is opened, and kept in the
  app's cache; see `lib/core/audio/narration_source.dart`. Bundling all of them
  would add over 100 MB to the download, which is the wrong trade for the
  phones and connections our buyers have.
- The library has one button that downloads everything not bundled, for a
  parent preparing the device before a flight. Until it is pressed, an
  unbundled story needs a connection the first time it is opened.
- The downloadable copies live in `narration/` at the repo root and are served
  from `NarrationConfig.remoteBaseUrl`. **Every story has one there**, bundled
  or not: the bundled set is chosen by measured length, lengths move when a clip
  is re-rendered, and a story that dropped out of the twenty with no narration
  copy would be a story that does not play. So a bundled story has two copies on
  purpose, and this folder plus `narration/` is the correct state. A bundled copy
  without its narration copy is the defect.
- The reader shows a disabled control that says جارٍ تحميل الصوت while a clip is
  being fetched, and no player at all for a story with no narration.
