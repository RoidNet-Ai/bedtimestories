# Bedtime Stories (bedtimestories)

`com.roidnet.bedtimestories` — Arabic bedtime stories for parents to read aloud.

## The one job
Tonight's story, ready in ten seconds, at a size an adult can read in dim light.
Pick a length, one story opens, big text, next page, the end. Nothing else.

## Content
- Original stories written for this app. No published story is adapted and no
  third-party character is used; a test fails if a known franchise name appears.
- Every story is Arabic, split into short pages sized for one screen at large
  text, and ends with read-together prompts (not a quiz).
- Bank: 70 stories in two duration sections (49 shorter, 21 longer).
`test/data_test.dart` asserts the shape, the Arabic-only pages, the word
count against each story's label, and the absence of borrowed character
names.

## Audience and ads
For parents/general audience, not a kids app (owner decision 2026-12-15
evening: it will not be listed as a children's app). All five ad formats
run like the rest of the fleet, and Pro removes every one:
- banner directly above the bottom navigation bar;
- interstitial only at a natural break (leaving a finished story), capped,
  never during reading;
- app-open on return from background, never on first launch;
- native in the story list, labelled as an ad;
- rewarded entry visible before the free stories run out, unlocking one
  locked story.
UMP consent runs before the ads SDK initialises. Purchase/restore and
external links stay behind an arithmetic parental gate. The first-run note
says the adult reads to the child, and tells them to skip any story their
child finds frightening.

## Typography
The app is **Arabic only**, so the whole theme is drawn in **Almarai**,
bundled in `assets/fonts/almarai` (Regular/Bold/ExtraBold plus the SIL OFL 1.1
licence), Latin digits (0-9) are used for every number a user sees, including store
prices: a localised price string such as Arabic-Indic digits is converted by
`latinDigits` before display, and guard tests keep Arabic-Indic digits and
locale `NumberFormat` out of the UI.
`test/screenshot_test.dart` renders the screens with the real font and asserts
the resolved style is Almarai.

## Monetisation
- Six products, one entitlement `pro`, ids
  `com.roidnet.bedtimestories.pro_weekly` / `pro_monthly` / `pro_yearly` /
  `pro_yearly_discount` / `pro_lifetime` / `pro_lifetime_discount`
  (Play, App Store and RevenueCat must match). The first paywall shows the
  four regular products only; closing it immediately shows the discount
  offer (yearly_discount + lifetime_discount), and closing that goes home.
  Prices always come from the store and render in Latin digits.
- Free set: 24 of 70 stories — 35% per duration section (17 of 49
  five-minute, 7 of 21 ten-minute), balanced across age bands and themes.
- The paywall shows once after onboarding (never during it, never to a
  subscriber), and from a locked story's locked screen.
- Fail-closed: without `RC_ANDROID_KEY` / `RC_IOS_KEY`, or if RevenueCat
  init fails, free stories stay open and paid stories stay locked; a cached
  entitlement still unlocks. `test/fail_closed_test.dart` and
  `test/free_path_test.dart` cover that.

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
- iOS privacy manifest (`ios/Runner/PrivacyInfo.xcprivacy`): no tracking;
  Device ID / Advertising Data / Product Interaction for the Google Mobile
  Ads SDK, Purchase History / User ID for RevenueCat.
- AdMob app/unit ids are the real committed ones (Android app
  ~9249176651, iOS app ~4843027781, all five formats per platform in
  `lib/core/ads/ads_ids.dart`, live-verified by admob_state run
  49609114899); Google's sample publisher is rejected in code, so no test
  ad ID can reach a release build.

Not released. Not published to any store.
