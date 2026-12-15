import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// String table. All user-facing text goes through here.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = _table['ar']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return d(value);
  }

  /// A string that carries a count, in the form this language needs for that
  /// number. Falls back to the plain key when a form has not been written.
  String tn(String key, int n, [Map<String, String> args = const {}]) {
    final formed = '${key}_${arCountForm(n)}';
    return t(has(formed) ? formed : key, {...args, 'n': '$n'});
  }

  /// True when the table has [key], in this locale.
  bool has(String key) => _table['ar']!.containsKey(key);

  /// A numeral the user will read. Latin digits (0-9) always, even when the
  /// store localises a price into Arabic-Indic digits.
  String d(String value) => latinDigits(value);

  /// The Arabic table, for the guard test that keeps Arabic-Indic digits out.
  static Map<String, String> get arabicTable => _table['ar']!;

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
      // onboarding
      'welcomeTitle': 'حكاية واحدة، كل ليلة',
      'welcomeSub': 'اختر حكاية، واقرأها لطفلك بخط كبير.',
      'welcomeB1': 'حكايات بصوتها',
      'welcomeB2': 'خط كبير لليل',
      'welcomeB3': 'أسئلة تتحدثان عنها معًا',
      'onboardingDone': 'لنبدأ',
      // home
      'homeKicker': 'حكاية الليلة',
      'homeSub': 'كم دقيقة لديك الآن؟',
      'pickHint': 'تفتح الحكاية مباشرة، وبخط كبير.',
      'libraryLink': 'كل الحكايات',
      'storiesCount': '{n} حكاية',
      'minutesShort': '{n} دقائق',
      // reader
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
      // library
      'libraryTitle': 'كل الحكايات',
      // offline pack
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
      'theme_going-to-sleep': 'النوم',
      'theme_nature': 'الطبيعة',
      'theme_family': 'العائلة',
      'theme_patience': 'الصبر',
      'theme_sharing': 'المشاركة',
      'theme_animals': 'الحيوانات',
      'theme_honesty': 'الصدق',
      'theme_heritage': 'التراث',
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
      // disclaimer
      'disclaimerTitle': 'قبل أن نبدأ',
      'disclaimerBody': 'اقرأ الحكاية لطفلك بصوت عالٍ. الشراء خلف سؤال للآباء. إن أخافت حكاية طفلك، تخطَّها واختر غيرها.',
      'disclaimerAccept': 'فهمت',
      // settings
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
      'settingsResetConfirm':
          'سيمسح هذا ما قرأته وإعداداتك على هذا الجهاز. متابعة؟',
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
      // parental gate
      'gateTitle': 'للآباء فقط',
      'gateBody': 'أجب عن السؤال لتتابع.',
      'gateBodyPurchase': 'أجب عن السؤال لتتابع.',
      'gatePrompt': 'كم يساوي {a} + {b}؟',
      'gatePromptMultiply': 'كم يساوي {a} × {b}؟',
      'gateHint': 'الجواب',
      'gateWrong': 'الجواب غير صحيح. حاول مرة أخرى.',
      'gateContinue': 'متابعة',
      // paywall
      'paywallTitle': 'كل الحكايات',
      'paywallSub': 'افتح كل الحكايات بصوتها، بلا إعلانات.',
      'paywallB1': 'كل الحكايات مفتوحة',
      'paywallB2': 'حكايات جديدة لاحقًا',
      'paywallB3': 'بلا إعلانات',
      'paywallCta': 'افتح كل الحكايات',
      'paywallUnavailable':
          'الخطط غير متاحة الآن. تحقق من الاتصال وحاول مجددًا.',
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
