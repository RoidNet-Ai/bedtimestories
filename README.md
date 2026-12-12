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
- no ads of any kind, no analytics, no third-party SDK that collects anything;
- every external link (website, WhatsApp, privacy, terms, store rating, share)
  sits behind an arithmetic parental gate;
- no in-app purchases and no billing code at all;
- the first-run note says the adult reads to the child, and tells them to skip
  any story their child finds frightening.

**Monetisation is deliberately left open** (see the delivery report): free now,
no ads wired, no IAP wired.

## Technical
- Flutter, Riverpod, GoRouter, shared_preferences. Offline, no account.
- Arabic and English UI strings; stories are Arabic only.
- Text size control (normal / large / largest) applied to the reading page.
- iOS privacy manifest (`ios/Runner/PrivacyInfo.xcprivacy`): no tracking, no
  collected data types, UserDefaults access (CA92.1).
- No AdMob anywhere, so no test ad ID can reach a release build.

Not released. Not published to any store.
