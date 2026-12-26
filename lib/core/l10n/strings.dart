import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// String table. All user-facing text goes through here.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  /// This language's table. A key the second table has not carried over yet
  /// reads from the Arabic one, so a missing translation is Arabic copy rather
  /// than a raw key on screen.
  Map<String, String> get _strings => _table[code] ?? _table['ar']!;

  String t(String key, [Map<String, String> args = const {}]) {
    var value = _strings[key] ?? _table['ar']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return d(value);
  }

  /// A string that carries a count, in the form this language needs for that
  /// number. Falls back to the plain key when a form has not been written.
  String tn(String key, int n, [Map<String, String> args = const {}]) {
    final formed = '${key}_${countForm(n)}';
    return t(has(formed) ? formed : key, {...args, 'n': '$n'});
  }

  /// The form a count takes here: Arabic counts a noun in six ways, English in
  /// two, so the same call reads correctly in both.
  String countForm(int n) =>
      code == 'en' ? (n == 1 ? 'one' : 'other') : arCountForm(n);

  /// True when the table has [key], in this locale.
  bool has(String key) => _strings.containsKey(key);

  /// A numeral the user will read. Latin digits (0-9) always, even when the
  /// store localises a price into Arabic-Indic digits.
  String d(String value) => latinDigits(value);

  /// The Arabic table, for the guard test that keeps Arabic-Indic digits out.
  static Map<String, String> get arabicTable => _table['ar']!;

  /// The English table, for the guard test that keeps Arabic letters and
  /// Arabic-Indic digits out of it.
  static Map<String, String> get englishTable => _table['en']!;

  /// The languages the tables answer for, so a guard that has to run per
  /// language runs for the next table too instead of the two written today.
  static Iterable<String> get debugLocales => _table.keys;

  /// Every key any locale table carries, for the font-coverage test: a string
  /// the tables can answer has to be drawable in the faces the app ships.
  static Iterable<String> get debugKeys =>
      _table.values.expand((m) => m.keys).toSet();

  static const Map<String, Map<String, String>> _table = {
    'ar': {
      'appName': 'حكايات قبل النوم',
      'tabTonight': 'الليلة',
      'tabLibrary': 'الحكايات',
      'tabSettings': 'الإعدادات',
      'pressBackAgain': 'اضغط رجوع مرة أخرى للخروج',
      'back': 'رجوع',
      'next': 'التالي',
      'cancel': 'إلغاء',
      'ok': 'حسنًا',
      'close': 'إغلاق',
      'retry': 'إعادة المحاولة',
      'welcomeTitle': 'حكاية واحدة، كل ليلة',
      'welcomeSub': 'اختر حكاية، واقرأها لطفلك بخط كبير.',
      'welcomeB1': 'حكايات بصوتها',
      'welcomeB2': 'خط كبير لليل',
      'welcomeB3': 'أسئلة تتحدثان عنها معًا',
      'onboardingDone': 'لنبدأ',
      'homeKicker': 'حكاية الليلة',
      'homeSub': 'كم دقيقة لديك الآن؟',
      'pickHint': 'تفتح الحكاية مباشرة، وبخط كبير.',
      'libraryLink': 'كل الحكايات',
      'storiesCount': '{n} حكاية',
      'minutesShort': '{n} دقائق',
      'pageOf': '{i} من {n}',
      'audioLoading': 'جارٍ تحميل الصوت',
      'audioUnavailable': 'تعذّر تشغيل التسجيل',
      'audioNone': 'لا يوجد تسجيل لهذه الحكاية بعد',
      'fromStart': 'من البداية',
      'endTitle': 'النهاية',
      'promptsTitle': 'تحدّثا عنها معًا',
      'moralTitle': 'الحكمة من الحكاية',
      'filterAll': 'الكل',
      'ageLabel': '{n} سنوات',
      'anotherStory': 'حكاية أخرى',
      'readAgain': 'اقرأها مرة أخرى',
      'doneHome': 'تم',
      'libraryTitle': 'كل الحكايات',
      'offlineTitle': 'للقراءة بلا إنترنت',
      'offlineBody': 'نزّل الحكايات للقراءة بلا شبكة.',
      'offlineDownload': 'نزّل الباقي',
      'offlineDownloading': 'ينزل {n} من {m}',
      'offlineReady': 'جاهزة بلا إنترنت',
      'offlineFailed': 'تعذّر التنزيل. حاول لاحقًا.',
      'offlineReadyMark': 'جاهزة بلا إنترنت',
      'filterAge': 'العمر',
      'ageAll': 'كل الأعمار',
      'age35': '3 إلى 5 سنوات',
      'age57': '5 إلى 7 سنوات',
      'age79': '7 إلى 9 سنوات',
      'filterTheme': 'الموضوع',
      'themeAll': 'كل المواضيع',
      'theme_courage': 'الشجاعة',
      'theme_kindness': 'اللطف',
      'theme_nature': 'الطبيعة',
      'theme_family': 'العائلة',
      'theme_patience': 'الصبر',
      'theme_sharing': 'المشاركة',
      'theme_animals': 'الحيوانات',
      'theme_honesty': 'الصدق',
      'theme_heritage': 'التراث',
      'theme_going-to-sleep': 'النوم',
      'filterEmpty': 'لا حكاية هنا. جرّب تصفية أخرى.',
      'librarySub': 'اختر حكاية.',
      'libraryFree': '{n} حكاية مجانية من {m}، وتبقى مجانية.',
      'readTag': 'قُرئت',
      'favoritesOnly': 'المفضلة فقط',
      'favoritesLink': 'المفضلة ({n})',
      'favoritesSub': 'حكاياتك المفضلة.',
      'audioLength': 'مدة الحكاية',
      'playNarration': 'تشغيل الحكاية',
      'pauseNarration': 'إيقاف الحكاية مؤقتًا',
      'favoritesShowAll': 'كل الحكايات',
      'favoritesEmpty': 'اضغط القلب داخل أي حكاية لحفظها هنا.',
      'favoriteAdd': 'أضف إلى المفضلة',
      'favoriteRemove': 'أزل من المفضلة',
      'disclaimerTitle': 'قبل أن نبدأ',
      'disclaimerBody': 'اقرأ الحكاية لطفلك بصوت عالٍ. الشراء خلف سؤال للآباء. إن أخافت حكاية طفلك، تخطَّها واختر غيرها.',
      'disclaimerAccept': 'فهمت',
      'settingsTitle': 'الإعدادات',
      'settingsTheme': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'settingsText': 'حجم الخط في الحكاية',
      'textNormal': 'عادي',
      'textLarge': 'كبير',
      'textLarger': 'أكبر',
      'settingsAbout': 'حول التطبيق',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'ما تقرأه يبقى على جهازك. تظهر إعلانات في النسخة المجانية وتختفي مع النسخة الكاملة.',
      'settingsReset': 'إعادة ضبط كل شيء',
      'settingsResetConfirm': 'سيمسح هذا ما قرأته وإعداداتك على هذا الجهاز. متابعة؟',
      'settingsResetYes': 'إعادة ضبط',
      'contactWhatsapp': 'تواصل معنا عبر واتساب',
      'share': 'شارك التطبيق',
      'rate': 'قيّم التطبيق',
      'minutesShort_one': 'دقيقة',
      'minutesShort_two': 'دقيقتان',
      'minutesShort_few': '{n} دقائق',
      'minutesShort_many': '{n} دقيقة',
      'minutesShort_other': '{n} دقيقة',
      'libraryFree_one': 'حكاية مجانية واحدة من {m}، وتبقى مجانية.',
      'libraryFree_two': 'حكايتان مجانيتان من {m}، وتبقى مجانية.',
      'libraryFree_few': '{n} حكايات مجانية من {m}، وتبقى مجانية.',
      'libraryFree_many': '{n} حكاية مجانية من {m}، وتبقى مجانية.',
      'libraryFree_other': '{n} حكاية مجانية من {m}، وتبقى مجانية.',
      'gateTitle': 'للآباء فقط',
      'gateBody': 'أجب عن السؤال لتتابع.',
      'gateBodyPurchase': 'أجب عن السؤال لتتابع.',
      'gatePrompt': 'كم يساوي {a} + {b}؟',
      'gatePromptMultiply': 'كم يساوي {a} × {b}؟',
      'gateHint': 'الجواب',
      'gateWrong': 'الجواب غير صحيح. حاول مرة أخرى.',
      'gateContinue': 'متابعة',
      'paywallTitle': 'كل الحكايات',
      'paywallSub': 'افتح كل الحكايات بصوتها، بلا إعلانات.',
      'paywallB1': 'كل الحكايات مفتوحة',
      'paywallB2': 'حكايات جديدة لاحقًا',
      'paywallB3': 'بلا إعلانات',
      'paywallCta': 'افتح كل الحكايات',
      'paywallUnavailable': 'الخطط غير متاحة الآن. تحقق من الاتصال وحاول مجددًا.',
      'paywallRestore': 'استعادة الشراء',
      'paywallNotNow': 'ليس الآن',
      'paywallLegal': 'الاشتراك يتجدد تلقائيًا ما لم يُلغَ من حساب المتجر قبل نهاية الفترة. مدى الحياة دفعة واحدة.',
      'paywallThanks': 'تم الفتح. شكرًا لكم!',
      'purchaseFailed': 'لم يكتمل الشراء. لم يُخصم أي مبلغ.',
      'rewardedCta': 'شاهد إعلانًا لفتح هذه الحكاية',
      'rewardedEntry': 'شاهد إعلانًا وافتح حكاية مقفلة',
      'adLabel': 'إعلان',
      'rewardedUnavailable': 'الإعلان غير متاح الآن. الحكاية ما زالت مقفلة، ويمكنك المحاولة لاحقًا.',
      'paywallBestOffer': 'العرض الأفضل',
      'discountTitle': 'عرض خاص',
      'discountSub': 'خصم على السنوي ومدى الحياة.',
      'planWeekly': 'أسبوعي',
      'planMonthly': 'شهري',
      'planYearly': 'سنوي',
      'planYearlyDiscount': 'سنوي مخفّض',
      'planLifetime': 'مدى الحياة',
      'planLifetimeDiscount': 'مدى الحياة مخفّض',
      'lockedTag': 'مقفلة',
      'lockedBody': 'هذه الحكاية في النسخة الكاملة.',
      'settingsLanguage': 'اللغة',
      'langArabic': 'العربية',
      'langEnglish': 'English',
      'langSystem': 'الجهاز',
    },
    'en': {
      'appName': 'Bedtime Stories',
      'tabTonight': 'Tonight',
      'tabLibrary': 'Stories',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to leave',
      'back': 'Back',
      'next': 'Next',
      'cancel': 'Cancel',
      'ok': 'OK',
      'close': 'Close',
      'retry': 'Try again',
      'welcomeTitle': 'One story, every night',
      'welcomeSub': 'Pick a story and read it to your child in large type.',
      'welcomeB1': 'Stories with narration',
      'welcomeB2': 'Large type for the night',
      'welcomeB3': 'Questions to talk about together',
      'onboardingDone': 'Let\'s begin',
      'homeKicker': 'Tonight\'s story',
      'homeSub': 'How many minutes do you have now?',
      'pickHint': 'The story opens straight away, in large type.',
      'libraryLink': 'All stories',
      'storiesCount': '{n} stories',
      'minutesShort': '{n} minutes',
      'pageOf': '{i} of {n}',
      'audioLoading': 'Loading the narration',
      'audioUnavailable': 'The narration would not play',
      'audioNone': 'This story has no narration yet',
      'fromStart': 'From the start',
      'endTitle': 'The end',
      'promptsTitle': 'Talk about it together',
      'moralTitle': 'What the story teaches',
      'filterAll': 'All',
      'ageLabel': 'ages {n}',
      'anotherStory': 'Another story',
      'readAgain': 'Read it again',
      'doneHome': 'Done',
      'libraryTitle': 'All stories',
      'offlineTitle': 'Read without internet',
      'offlineBody': 'Download the stories to read them with no network.',
      'offlineDownload': 'Download the rest',
      'offlineDownloading': 'Downloading {n} of {m}',
      'offlineReady': 'Ready without internet',
      'offlineFailed': 'The download failed. Try later.',
      'offlineReadyMark': 'Ready without internet',
      'filterAge': 'Age',
      'ageAll': 'All ages',
      'age35': '3 to 5 years',
      'age57': '5 to 7 years',
      'age79': '7 to 9 years',
      'filterTheme': 'Theme',
      'themeAll': 'All themes',
      'theme_courage': 'Courage',
      'theme_kindness': 'Kindness',
      'theme_nature': 'Nature',
      'theme_family': 'Family',
      'theme_patience': 'Patience',
      'theme_sharing': 'Sharing',
      'theme_animals': 'Animals',
      'theme_honesty': 'Honesty',
      'theme_heritage': 'Heritage',
      'theme_going-to-sleep': 'Sleep',
      'filterEmpty': 'No story here. Try another filter.',
      'librarySub': 'Pick a story.',
      'libraryFree': '{n} free stories of {m}, and they stay free.',
      'readTag': 'Read',
      'favoritesOnly': 'Favourites only',
      'favoritesLink': 'Favourites ({n})',
      'favoritesSub': 'The stories you kept.',
      'audioLength': 'Story length',
      'playNarration': 'Play the story',
      'pauseNarration': 'Pause the story',
      'favoritesShowAll': 'All stories',
      'favoritesEmpty': 'Tap the heart inside any story to keep it here.',
      'favoriteAdd': 'Add to favourites',
      'favoriteRemove': 'Remove from favourites',
      'disclaimerTitle': 'Before we begin',
      'disclaimerBody': 'Read the story to your child aloud. Buying sits behind a question for parents. If a story frightens your child, skip it and pick another.',
      'disclaimerAccept': 'I understand',
      'settingsTitle': 'Settings',
      'settingsTheme': 'Appearance',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsText': 'Text size in the story',
      'textNormal': 'Normal',
      'textLarge': 'Large',
      'textLarger': 'Largest',
      'settingsAbout': 'About the app',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody': 'What you read stays on your device. Ads appear in the free version and go away with the full version.',
      'settingsReset': 'Reset everything',
      'settingsResetConfirm': 'This clears what you have read and your settings on this device. Continue?',
      'settingsResetYes': 'Reset',
      'contactWhatsapp': 'Contact us on WhatsApp',
      'share': 'Share the app',
      'rate': 'Rate the app',
      'minutesShort_one': 'minute',
      'minutesShort_other': '{n} minutes',
      'libraryFree_one': 'One free story of {m}, and it stays free.',
      'libraryFree_other': '{n} free stories of {m}, and they stay free.',
      'gateTitle': 'For parents only',
      'gateBody': 'Answer the question to continue.',
      'gateBodyPurchase': 'Answer the question to continue.',
      'gatePrompt': 'What is {a} + {b}?',
      'gatePromptMultiply': 'What is {a} × {b}?',
      'gateHint': 'Answer',
      'gateWrong': 'That is not right. Try again.',
      'gateContinue': 'Continue',
      'paywallTitle': 'All the stories',
      'paywallSub': 'Open every story with its narration, without ads.',
      'paywallB1': 'Every story open',
      'paywallB2': 'New stories later',
      'paywallB3': 'No ads',
      'paywallCta': 'Open all the stories',
      'paywallUnavailable': 'The plans are not available now. Check the connection and try again.',
      'paywallRestore': 'Restore purchase',
      'paywallNotNow': 'Not now',
      'paywallLegal': 'The subscription renews automatically unless you cancel it in your store account before the period ends. Lifetime is a single payment.',
      'paywallThanks': 'It is open. Thank you!',
      'purchaseFailed': 'The purchase did not complete. Nothing was charged.',
      'rewardedCta': 'Watch an ad to open this story',
      'rewardedEntry': 'Watch an ad and open a locked story',
      'adLabel': 'Ad',
      'rewardedUnavailable': 'The ad is not available now. The story stays locked, and you can try later.',
      'paywallBestOffer': 'Best offer',
      'discountTitle': 'A special offer',
      'discountSub': 'A discount on yearly and lifetime.',
      'planWeekly': 'Weekly',
      'planMonthly': 'Monthly',
      'planYearly': 'Yearly',
      'planYearlyDiscount': 'Yearly, discounted',
      'planLifetime': 'Lifetime',
      'planLifetimeDiscount': 'Lifetime, discounted',
      'lockedTag': 'Locked',
      'lockedBody': 'This story is in the full version.',
      'settingsLanguage': 'Language',
      'langArabic': 'Arabic',
      'langEnglish': 'English',
      'langSystem': 'Device',
    },
  };
}

/// The Arabic count form for [n]. Arabic counts a noun in six ways, and a
/// string with an interpolated number gets four of them wrong if it only has
/// a singular and a plural: one حكاية, two حكايتان, three to ten حكايات,
/// eleven and above back to حكاية.
///
/// Only the number one itself counts as one. A modulo-a-hundred shortcut
/// ("n % 100 == 1") turns every hundred-and-one into one and prints واحدة
/// where the noun should stand alone: 101 is قرأت 101 حكاية, not واحدة.
String arCountForm(int n) {
  if (n == 0) return 'zero';
  if (n == 1) return 'one';
  if (n == 2) return 'two';
  // Only the number one itself is "one". 101 and 102 are in the last bucket,
  // where the noun is a plain singular with no واحدة after it.
  final tens = n % 100;
  if (tens >= 3 && tens <= 10) return 'few';
  if (tens >= 11 && tens <= 99) return 'many';
  return 'other';
}

extension Tr on BuildContext {
  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);

  /// A string that carries a count, in the form Arabic needs for that number.
  /// Falls back to the plain key when a form has not been written, so a new
  /// count string is never a crash.
  String trn(String key, int n, [Map<String, String> args = const {}]) =>
      Strings.of(this).tn(key, n, args);
}
