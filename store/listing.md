# Bedtime Stories in Arabic: listing copy, and where every field lives

Written 14 Dec 2026. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own, not a translation stub.

## Google Play

| Field | Value | Characters |
| --- | --- | --- |
| App name, en-US (limit 30) | `Arabic Bedtime Stories to Read` | 30 / 30 |
| Short description, en-US (limit 80) | `Arabic Bedtime Stories: read aloud or listen, then talk about the story.` | 72 / 80 |
| Full description, en-US (limit 4,000) | `fastlane/metadata/android/en-US/full_description.txt` | 3043 / 4,000 |
| App name, ar (limit 30) | `حكايات قبل النوم بصوت هادئ` | 26 / 30 |
| Short description, ar (limit 80) | `حكايات قبل النوم بالعربية: من ثلاث دقائق إلى ثمان، للقراءة والاستماع.` | 69 / 80 |
| Full description, ar (limit 4,000) | `fastlane/metadata/android/ar/full_description.txt` | 2382 / 4,000 |
| Category | Education |  |
| Contains ads | Yes on Google Play. See `docs/store/store-forms.md` for child-directed AdMob and the platform-specific privacy answers. |  |
| In-app purchases | **yes**. One lifetime unlock (`pro_lifetime`). A build without the RevenueCat key shows no paywall and sells nothing. |  |
| Privacy policy | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |  |
| Terms of use | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA |
| --- | --- | --- |
| Name | `Bedtime Stories in Arabic` (25 / 30) | `حكايات قبل النوم` (16 / 30) |
| Subtitle | `70 Arabic stories, read aloud` (29 / 30) | `حكايات عربية للقراءة بصوت عالٍ` (30 / 30) |
| Keywords | `kids,narration,children,audio,toddler,story time,picture book,offline,family,illustrated` (88 / 100 bytes) | `قصص,أطفال,استماع,حكاية,سرد,تسجيل,رسوم,قارئ,عائلة,فصحى` (97 / 100 bytes) |
| Description | `description.txt` (1649 / 4,000) | `description.txt` (1381 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Education |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html (English and Arabic on one page, written for these ten apps).
- Terms of use: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html (English and Arabic, same page pair).
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- No phone number goes in any listing field. The app shows +963 933 025 098 in Settings; the listing still does not print it, because the stores take a support email and not a number.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| 70 stories | `assets/stories/stories.json` |
| three to eight minutes | `assets/stories/audio_lengths.json`; `test/store_copy_test.dart` holds the copy to the clip lengths |

## Language

The stories are in Arabic; the UI is in Arabic and English. The English listing says so.

## Ads

The Android release is configured for child-directed, non-personalized AdMob banners. Its source manifest removes the Android advertising ID permission. The iOS app does not configure ad delivery. See [the store forms](../docs/store/store-forms.md) for the disclosures and release checks. The full descriptions make no advertising claim.
