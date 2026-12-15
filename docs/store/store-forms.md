# Store record: Bedtime Stories in Arabic

Written 14 Dec 2026. This is the answer sheet for Play Console and App Store Connect. Nothing here is uploaded automatically, and the listing copy is in `fastlane/metadata/`.

## Category

- Google Play: **Education**
- App Store: **Education** (primary). No secondary category.

## Links the listing carries

- Privacy policy URL: https://roidnet.com/links/app-privacy.html
- Terms of use URL: https://roidnet.com/links/app-terms.html
- Both are the shared RoidNet policy pages linked from the app, the paywall and both listings. Contact phone for listings: +905510185488.

## Ads and purchases

- Google Play, Contains ads: **Yes**. The only ad is an optional, parent-chosen rewarded ad behind the parental gate that unlocks one locked story. No banner/interstitial/app-open ad exists in the code; nothing is shown to the child or during reading.
- Requests are child-directed (AgeRestrictedTreatment.child), capped at rating G, non-personalised, UMP consent with under-age-of-consent tagging runs before the SDK is initialised, and `canRequestAds()` gates loading. Android removes the AD_ID permission; iOS collects no IDFA and shows no ATT prompt. AdMob: Android app ca-app-pub-1953373847953177~9249176651, iOS app ca-app-pub-1953373847953177~4843027781; rewarded units Android /3180968465, iOS /2630304127 (committed in lib/core/ads/ads_ids.dart).
- In-app purchases: **Yes**. Six products, entitlement `pro`: com.roidnet.bedtimestories.pro_weekly / pro_monthly / pro_yearly / pro_yearly_discount (subscriptions) and pro_lifetime / pro_lifetime_discount (one-time, discount is the paywall hero). Free set: 24 of 70 stories (17 of 49 five-minute, 7 of 21 ten-minute = 35% per section). Fail-closed: no RevenueCat key or a failed init keeps paid stories locked.

## Google Play content rating (IARC questionnaire)

The ads and digital purchase answers are Yes. The app ships no user-generated content, no user-to-user interaction, no third-party web browsing, no violence, no sexual content, no profanity, no drugs and no gambling.

| Question | Answer |
| --- | --- |
| Violence (cartoon, realistic, blood) | No |
| Sexuality, nudity, suggestive content | No |
| Profanity or crude humour | No |
| Controlled substances (drugs, alcohol, tobacco) | No |
| Gambling (real or simulated) | No |
| User-generated content, or users interacting | No |
| Shares the user's location | No |
| Shares personal information | No |
| Digital purchases | Yes |
| Contains ads | Yes |

## App Store age rating

The app rates **4+**.

| Question | Answer |
| --- | --- |
| Cartoon or fantasy violence | None |
| Realistic violence | None |
| Prolonged graphic or sadistic realistic violence | None |
| Profanity or crude humour | None |
| Mature or suggestive themes | None |
| Horror or fear themes | None |
| Medical or treatment information | None |
| Alcohol, tobacco or drug use | None |
| Simulated gambling | None |
| Sexual content or nudity | None |
| Graphic sexual content and nudity | None |
| Gambling and contests | None |
| Unrestricted web access | None |
| User-generated content | None |

## Google Play Data safety: Android release with ads

- **Does the app collect or share any of the required data types? Yes.** The Google Mobile Ads SDK handles data even though the application has no standalone analytics service. Use the [Google Ads SDK disclosure](https://developers.google.com/admob/android/privacy/play-data-disclosure) for the SDK shipped in the release when entering the form.
- **Android advertising ID (AAID): No.** `android/app/src/main/AndroidManifest.xml` removes `com.google.android.gms.permission.AD_ID`. Verify the permission is absent in the merged release manifest and confirm on the release build that the app does not transmit AAID. Do not copy the ads-on AAID answer used by general-audience apps. [Google Play Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) prohibits sending AAID from children or users of unknown age.
- **Device or other IDs: Yes for SDK data as applicable**, including app-scoped identifiers handled by the ads SDK and the anonymous purchase user identifier used by RevenueCat. App-scoped IDs are not the Android advertising ID. Where the ads SDK shares other IDs, disclose sharing with Google for its documented purposes; use the SDK version and Android release configuration to confirm the fields.
- The ads SDK disclosure also identifies IP address (which may infer approximate location), product interactions, and diagnostics, including performance data and crash logs. Check these categories and their documented purposes against the release SDK before filling the form. Do not answer “not collected” merely because the app does not use Firebase; this SDK is separate.
- Purchase history: collected for app functionality. Data is encrypted in transit per the SDK documentation. The app's own data can be cleared on the device. Privacy requests: info@roidnet.com.

## Apple App Privacy: iOS build with rewarded ads

- **Tracking: No.** Child-directed, non-personalised rewarded ads only; no IDFA, no ATT prompt. PrivacyInfo.xcprivacy declares Device ID, Advertising Data and Product Interaction (not linked, not tracking, Third-Party Advertising) for the Google Mobile Ads SDK, plus Purchase History and User ID (App Functionality) for RevenueCat.
- GADApplicationIdentifier is committed in ios/Runner/Info.plist with the SKAdNetwork list. If the app is placed in the Kids Category, confirm the rewarded-only, parent-gated placement against Apple's Kids rules before submission.

## Before submitting

This is a source review, updated 15 Dec 2026, not a release APK/IPA or network test. Verify the merged release manifests, configured ad SDKs and actual data transmitted. Verify the shared privacy page describes the parent-gated rewarded ad before submission. No console answers were submitted from here.
