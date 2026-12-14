# Bedtime Stories (bedtimestories)

`com.roidnet.bedtimestories` — Arabic bedtime stories for parents to read aloud.

## The one job
Tonight's story, ready in ten seconds, at a size an adult can read in dim light.
Pick 5 or 10 minutes, one story opens, big text, next page, the end. Nothing else.

## Content
- Original stories written for this app. No published story is adapted and no
  third-party character is used; a test fails if a known franchise name appears.
- Every story is Arabic, split into short pages sized for one screen at large
  text, and ends with read-together prompts (not a quiz).
- Bank: 20 stories, 7,763 words. 12 five-minute stories (8 pages each) and 8
ten-minute stories (14-15 pages each). `test/data_test.dart` asserts the shape,
the Arabic-only pages, the word count against each story's label, and the
absence of borrowed character names.

## Child-directed
This app is designed for children, so:
- ads are on: a Google AdMob banner, which uses the device's advertising identifier.
  No analytics SDK, and no other third-party SDK that collects anything;
- every external link (website, WhatsApp, privacy, terms, store rating, share)
  sits behind an arithmetic parental gate;
- no in-app purchases and no billing code at all;
- the first-run note says the adult reads to the child, and tells them to skip
  any story their child finds frightening.

**Monetisation**: free, with a Google AdMob banner wired from `lib/core/ads/ad_config.dart`.
The billing code shows no paywall unless the build carries a RevenueCat key.

## Typography
The app is **Arabic only**, so the whole theme is drawn in **Almarai**,
bundled in `assets/fonts/almarai` (Regular/Bold/ExtraBold plus the SIL OFL 1.1
licence), which also makes the digits inside Arabic sentences match.
`test/screenshot_test.dart` renders the screens with the real font and asserts
the resolved style is Almarai.

## Monetisation
- One unlock: the whole story bank. Product ids `pro_yearly` and `pro_lifetime`
  (Play, App Store and RevenueCat must match), entitlement `pro`.
- The paywall never appears on open. It appears after the parent has read three
  stories, or when they tap a locked story; the first six stories stay free.
- In this child-directed app every purchase and restore action sits behind the
  parental gate.
- Safe with no store side: without `RC_ANDROID_KEY` / `RC_IOS_KEY` billing stays
  unconfigured and nothing is gated; an empty offering shows a message and a way
  out rather than a dead button. `test/free_path_test.dart` covers that.

## Narration
- One narrator for the whole catalogue: voice and delivery style live in
  `lib/core/config/narration_config.dart` (voice `Sulafat`, warm bedtime
  storyteller, Modern Standard Arabic, fixed style).
- A long story is read in more than one clip: the speech tool refuses output
  over 10 MB, so anything past roughly three minutes is rendered in parts
  (`s40_1.m4a`, `s40_2.m4a`) and the reader plays them in order as one reading.
  The player holds them as a playlist, so position and duration are the whole
  story's and seeking crosses a part boundary silently. A story plays whole or
  not at all: if one part is missing it does not play rather than stop
  mid-sentence. Single-clip stories keep the plain `s40.m4a` name.
- Audio ships per story as mono AAC in an m4a, which plays on both platforms,
  normalised to -16 LUFS with a -1.5 dBTP ceiling at 128 kbps. The first ten
  stories are bundled in `assets/stories/audio`; the rest are fetched once from
  `narration/` and cached. `scripts/normalize_audio.py --check` fails if any
  clip drifts off that target.
- `scripts/build_audio.sh <wav-dir>` turns narrator WAVs into both files.
- The reader shows play, pause and scrub only when a story actually has audio;
  the session is configured for spoken playback and iOS declares the audio
  background mode, so a story keeps playing with the screen off.
- No runtime fetching. When the catalogue is large enough to justify it, the
  switch is per-story download on first open, not before.

## Technical
- Flutter, Riverpod, GoRouter, shared_preferences. Offline, no account.
- **One locale: Arabic.** One string table, `lib/core/l10n/strings.dart`, one
  entry in `supportedLocales`, no language control anywhere in the app. The
  owner decided this on 2026-12-13: the stories are read in Arabic, so an
  English shell around them made no sense to him. `test/strings_test.dart`
  fails if a second table comes back.
- The stories themselves still carry their English pages in `stories.json`,
  one per Arabic page, because that is story content rather than UI chrome and
  deleting 67 translations is the owner's call, not a side effect of the
  locale change. Nothing in the UI can reach them now.
- `tools/l10n_content_gate.py` fails the build if a declared language stops
  delivering content, and the declared language is Arabic alone.
- Text size control (normal / large / largest) applied to the reading page.
- iOS privacy manifest (`ios/Runner/PrivacyInfo.xcprivacy`): no tracking, no
  collected data types, UserDefaults access (CA92.1).
- No AdMob *test* id anywhere: the app carries its own app id and banner unit, and
  `AdConfig.isReal` refuses Google's test publisher, so a test ad cannot reach a
  release build.

Not released. Not published to any store.
