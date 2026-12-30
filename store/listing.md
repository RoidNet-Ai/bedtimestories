# Bedtime Stories in Arabic: listing copy, and where every field lives

Updated 15 Dec 2026: not a kids app (parents/general, 18+), five AdMob formats, Arabic-only app; English listing describes the Arabic app and claims no English content. Latin digits 0-9 everywhere. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own. The app itself is Arabic only.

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
| Contains ads | Yes, both stores: banner, interstitial, app-open, native, rewarded. Pro removes all. See `docs/store/store-forms.md`. |  |
| In-app purchases | **yes**. Six products: weekly $2.99, monthly $4.99, yearly $19.99, yearly_discount $14.99 (Play `pro_yrdisc`), lifetime $34.99, lifetime_discount $24.99. |  |
| Privacy policy | https://roidnet.com/links/app-privacy.html |  |
| Terms of use | https://roidnet.com/links/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA |
| --- | --- | --- |
| Name | `Bedtime Stories in Arabic` (25 / 30) | `حكايات قبل النوم` (16 / 30) |
| Subtitle | `70 Arabic stories, read aloud` (29 / 30) | `حكايات عربية للقراءة بصوت عالٍ` (30 / 30) |
| Keywords | `arabic,parents,family,narration,audio,story time,picture book,offline,illustrated,read aloud,sleep` (98 / 100 bytes) | `حكايات,قصص,استماع,سرد,رسوم,عائلة,فصحى,قراءة,نوم,صوت` (93 / 100 bytes) |
| Description | `description.txt` (1797 / 4,000) | `description.txt` (1561 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Education |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet.com/links/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet.com/links/app-privacy.html (English and Arabic on one page, written for these ten apps).
- Terms of use: https://roidnet.com/links/app-terms.html (English and Arabic, same page pair).
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- Listing contact phone is +905510185488 (store contact). In-app contact is the Syrian WhatsApp button only, number never printed as text.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| 70 stories | `assets/stories/stories.json` |
| three to eight minutes | `assets/stories/audio_lengths.json`; `test/store_copy_test.dart` holds the copy to the clip lengths |

## Language

The stories and the app UI are in Arabic only (lib/app.dart forces Locale ar; supportedLocales is [ar]). English store frames carry English headlines over real Arabic in-app screens, and the English listing says the stories are Arabic. Never capture or ship an English in-app UI for this app.

## Ads

The Android release is configured for child-directed, non-personalized AdMob banners. Its source manifest removes the Android advertising ID permission. The iOS app does not configure ad delivery. See [the store forms](../docs/store/store-forms.md) for the disclosures and release checks. The full descriptions make no advertising claim.
