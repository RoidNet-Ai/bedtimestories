# Store record: Bedtime Stories in Arabic

Updated 15 Dec 2026 (owner decision, evening): **this is not a kids app**.
It is for parents / general audiences, it is not in Apple's Kids Category
and not in Google Play Families, and the free version carries all five
AdMob formats like the other RoidNet apps. The app and stories are Arabic
only; the English listing describes the Arabic app and claims no English
content. Nothing here is uploaded automatically, and the listing copy is
in `fastlane/metadata/`. No review submission before the owner's APK test
and explicit order.

## Category and audience

- Google Play: **Education**. Target audience: **18+** (parents / general),
  not directed at children, no Designed for Families.
- App Store: **Education** (primary), no secondary category, **not Kids
  Category** (`kidsAgeBand` is null live). Age rating 4+ by content, with
  `advertising=true` declared.

## Links the listing carries

- Privacy policy URL: https://roidnet.com/links/app-privacy.html
- Terms of use URL: https://roidnet.com/links/app-terms.html
- Contact phone for listings: +905510185488. Support email info@roidnet.com.

## Ads and purchases

- Contains ads: **Yes**, both stores. Five AdMob formats in the free
  version: banner (above the bottom bar), interstitial at natural breaks,
  app-open on return from background, native in lists (labeled as ads),
  and an optional rewarded ad that unlocks one locked story. Pro removes
  all ads.
- General-audience ad setup like the other apps: UMP consent before ad
  requests, ATT on iOS where applicable, **not** child-directed treatment,
  no under-age-of-consent tagging, AAID/IDFA handled as in the other
  general-audience apps (the code lane owns the SDK configuration; verify
  on the release build that no child-directed flags remain and that the
  AD_ID permission state matches this sheet before submitting).
- AdMob: Android app ca-app-pub-1953373847953177~9249176651, iOS app
  ca-app-pub-1953373847953177~4843027781, five ad units per platform.
- In-app purchases: **Yes**. Six products, entitlement `pro`:
  pro_weekly $2.99 / pro_monthly $4.99 / pro_yearly $19.99 /
  pro_yearly_discount $14.99 (Play id pro_yrdisc) subscriptions, and
  pro_lifetime $34.99 / pro_lifetime_discount $24.99 one-time.
  Free set: 24 of 70 stories (35% per duration section). Fail-closed:
  no RevenueCat key or a failed init keeps paid stories locked.
  Closing the first paywall shows the discount offer; closing that goes home.

## Google Play content rating (IARC questionnaire)

Ads and digital purchases: Yes. No user-generated content, no
user-to-user interaction, no third-party web browsing, no violence, no
sexual content, no profanity, no drugs, no gambling. Expected: Everyone /
PEGI 3.

## App Store age rating

4+ by content; every content question None/No, `advertising=true`,
`kidsAgeBand=null` (verified live 2026-12-15, run 49609149411).

## Google Play Data safety (general audience, AdMob five formats)

Same answers as the other general-audience RoidNet apps; use the Google
Mobile Ads SDK disclosure for the shipped SDK version.

- Collects/shares data: **Yes** (ads SDK + RevenueCat).
- **Advertising ID (AAID): Yes** - collected and shared with Google for
  advertising / fraud prevention, as in the other apps. (The earlier
  child-directed "AAID: No" answer is superseded by the not-a-kids-app
  decision; the release manifest must match before submitting.)
- Device or other IDs: Yes (ads SDK app-scoped IDs, RevenueCat anonymous
  user ID) - app functionality / advertising.
- Approximate location (IP-derived): Yes, shared with Google for advertising.
- App interactions / product interactions: Yes, advertising + analytics.
- Crash logs, diagnostics, performance data: Yes, analytics / app functionality.
- Purchase history: Yes, app functionality (RevenueCat).
- No account, no name/email/phone collected by the app, no precise
  location, no user-generated content.
- Encrypted in transit: Yes. Deletion requests: info@roidnet.com.

## Apple App Privacy (published answers, dashboard-verified 2026-12-16)

- **Tracking: None.** Nothing collected is used to track across apps or
  websites. iOS has no ATT prompt and every iOS ad request is explicitly
  non-personalised (`AdsIds.request`, `nonPersonalizedAds: true` on iOS);
  PrivacyInfo.xcprivacy declares `NSPrivacyTracking=false`.
- Linked to you: None (no account, no login; RevenueCat anonymous).
- Not linked (9): Device ID, Advertising Data, Product Interaction,
  Coarse Location, Performance Data (Third-Party Advertising + Analytics);
  Crash Data (Analytics + App Functionality); Other Diagnostic Data
  (Third-Party Advertising + Analytics + App Functionality); User ID and
  Purchase History (App Functionality). All Linked: No, Tracking: No.
- The questionnaire has no API; Muhammad published these answers in App
  Store Connect on 2026-12-17. The copy-ready list is on the dashboard page.

## Store images state (verified live 2026-12-15)

- Apple (run 49609149411): en-US and ar-SA, APP_IPHONE_67 10/10 COMPLETE
  (1320x2868) and APP_IPHONE_61 10/10 COMPLETE (1179x2556); header
  3840x1646 and search 3840x2560 placed per locale. **No iPad set** although
  the app is universal (TARGETED_DEVICE_FAMILY 1,2): Omar to supply
  APP_IPAD_PRO_3GEN_129 10 per locale (2048x2732).
- Play (run 49609136142): en-US and ar, icon 1 + featureGraphic 1 +
  phoneScreenshots 8/8 each; tablet sets 0. Production track empty.
- The current designed sets still show Arabic-Indic digits in the captured
  UI (and 5-or-10-minutes overlay copy; clips are 3-8 minutes), so Omar
  must regenerate every set with Latin digits 0-9 and correct length copy
  before submission. Apple re-upload is safe while PREPARE_FOR_SUBMISSION;
  a Play images/listing commit is auto-sent for review by Play (proven run
  49605254376), so Play re-upload waits for the owner's test and order.

## Before submitting

Verify on the exact release build: five ad formats actually shown, Latin
digits everywhere, discount paywall on first close, icon in the APK.
No console answers were submitted from here.
