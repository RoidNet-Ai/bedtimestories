# Store record: Bedtime Stories in Arabic

Written 14 Dec 2026. This is the answer sheet for Play Console and App Store Connect. Nothing here is uploaded automatically, and the listing copy is in `fastlane/metadata/`.

## Category

- Google Play: **Education**
- App Store: **Education** (primary). No secondary category.

## Links the listing carries

- Privacy policy URL: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html
- Terms of use URL: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html
- Both are the RoidNet policy pages, English and Arabic on one page, written for these ten apps. The older pages on roidnet.com are no longer linked from anything here.

## Ads and purchases

- Google Play, Contains ads: **Yes**. The intended Android release uses the Google Mobile Ads SDK (AdMob) for banners on the story list and library in builds with live Android ad-unit IDs. The paid entitlement hides the banners; it does not change the Play answer.
- Requests are child-directed, capped at rating G and marked non-personalized. Google UMP runs before the SDK is initialized, and the app checks `canRequestAds()` before enabling banners. Confirm the AdMob message and Families self-certified SDK version before submission.
- In-app purchases: **Yes**. One lifetime unlock (`pro_lifetime`). Use the actual release build and store product when verifying the purchase flow.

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

## Apple App Privacy: verify the shipped iOS build

- **Tracking: No for the currently configured app.** There is no ATT request, no iOS ad-unit configuration and no `GADApplicationIdentifier` in the checked-in iOS app. Do not mark tracking Yes merely because the Dart package includes the Google Mobile Ads SDK.
- The current iOS target does not configure ad delivery; do not select Identifiers > Device ID for ad delivery on the strength of the Android change. Keep the applicable purchase history and anonymous user ID disclosures for RevenueCat.
- **If ads are enabled in an iOS release**, use the [Google Mobile Ads iOS disclosure](https://developers.google.com/admob/ios/privacy/data-disclosure). Add **Identifiers > Device ID, Third-Party Advertising** if that build collects an advertising or app-/developer-scoped device ID, and declare other applicable SDK data and whether any data is linked or used for tracking. The tracking answer must reflect actual use, not the presence of ads. Confirm [Apple's Kids Category restrictions](https://developer.apple.com/app-store/review/guidelines/) before enabling ads in a Kids Category build.

## Before submitting

This is a source review, updated 15 Dec 2026, not a release APK/IPA or network test. Verify the merged release manifests, configured ad SDKs and actual data transmitted. The linked shared privacy page still says Bedtime Stories has no ads and must be updated to match the release before submission. No console answers were submitted from here.
