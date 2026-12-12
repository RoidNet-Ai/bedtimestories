# Narration

One file per story, named after the story id: `s01.m4a`, `s02.m4a`, …

- Voice and style are fixed in `lib/core/config/narration_config.dart`
  (voice: Sulafat, one warm storyteller for the whole catalogue).
- Format: AAC, mono, 48 kbps, m4a container. It plays on both iOS and Android,
  so one file serves both platforms and there is no Ogg twin to ship.
- Only the first stories are bundled here (`s01`–`s10`, ~1.2 MB each). Every
  story after them is fetched once, the first time it is opened, and kept in
  the app's cache; see `lib/core/audio/narration_source.dart`. Bundling all
  hundred would add hundreds of megabytes to the download.
- The downloadable copies live in `narration/` at the repo root and are served
  from `NarrationConfig.remoteBaseUrl`.
- The reader shows a disabled control that says جارٍ تحميل الصوت while a clip is
  being fetched, and no player at all for a story with no narration.
