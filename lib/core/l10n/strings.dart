import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// The one line this app says in English, and the reason it is not a row in the
/// table below: the table is one language by the owner's decision, and this is
/// not a translation of the app. It is the notice a reader whose device is in
/// English needs in order to know what they are holding, so it lives on its own
/// where nobody can mistake it for the start of a second locale.
const String contentLanguageNoteInEnglish =
    'The stories are in Arabic, and so is the app. There is no English version.';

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

  /// A numeral the user will read. Arabic UI shows Arabic-Indic digits.
  String d(String value) => arabicDigits(value);

  /// The Arabic table, for the guard test that keeps Latin digits out of it.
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
      'welcomeSub': 'اختر حكاية بحسب الوقت الذي لديك، وتفتح لك حكاية واحدة بخط كبير تقرأها لطفلك بصوت عالٍ. لا شيء آخر.',
      'welcomeB1': 'حكايات مكتوبة لهذا التطبيق، بلا شخصيات من قصص معروفة',
      'welcomeB2': 'خط كبير يُقرأ في ضوء خفيف',
      'welcomeB3': 'في النهاية: أسئلة تقرأها وتتحدثان عنها معًا',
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
      'offlineBody':
          'نزّل بقية الحكايات مرّة واحدة، لتقرأها في الطائرة أو حيث لا شبكة.',
      'offlineDownload': 'نزّل الباقي',
      'offlineDownloading': 'ينزل {n} من {m}',
      'offlineReady': 'كل الحكايات جاهزة للقراءة بلا إنترنت',
      'offlineFailed':
          'تعذّر تنزيل بعض الحكايات. جرّب مرّة أخرى حين تعود الشبكة.',
      'offlineReadyMark': 'جاهزة بلا إنترنت',
      'filterAge': 'العمر',
      'ageAll': 'كل الأعمار',
      'age35': '٣ إلى ٥ سنوات',
      'age57': '٥ إلى ٧ سنوات',
      'age79': '٧ إلى ٩ سنوات',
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
      'filterEmpty': 'لا حكاية بهذه التصفية. جرّب عمرًا آخر أو موضوعًا آخر.',
      'librarySub': 'اختر حكاية بنفسك. الحكايات التي قرأتها سابقًا معلّمة.',
      'libraryFree': '{n} حكاية مجانية من {m}، وتبقى مجانية.',
      'readTag': 'قُرئت',
      'favoritesOnly': 'المفضلة فقط',
      'favoritesLink': 'المفضلة ({n})',
      'favoritesSub': 'الحكايات التي وضعت قلبًا عليها. اضغط القلب داخل الحكاية لإزالتها من هنا.',
      'audioLength': 'مدة الحكاية',
      'playNarration': 'تشغيل الحكاية',
      'pauseNarration': 'إيقاف الحكاية مؤقتًا',
      'favoritesShowAll': 'كل الحكايات',
      'favoritesEmpty': 'لا حكاية في المفضلة بعد. اضغط القلب داخل أي حكاية لتعود إليها بسرعة.',
      'favoriteAdd': 'أضف إلى المفضلة',
      'favoriteRemove': 'أزل من المفضلة',
      // disclaimer
      'disclaimerTitle': 'قبل أن نبدأ',
      'disclaimerBody': 'حكايات هذا التطبيق مكتوبة خصيصًا له، ولا تعتمد على قصص منشورة أو شخصيات لأحد آخر.\n\nالتطبيق أداة قراءة للوالدين: يقرأ الوالد الحكاية بصوت عالٍ لطفله. لا إعلان يظهر للطفل: الإعلان الوحيد اختياري للوالدين خلف سؤال حسابي لفتح حكاية، ولا يظهر أثناء القراءة أبدًا، ولا يُفتح أي رابط خارجي أو شراء دون سؤال حسابي يمنع الأطفال من الضغط عليه.\n\nالأسئلة في نهاية كل حكاية ليست اختبارًا، بل بداية حديث.\n\nإن كان طفلك يخاف من شيء في حكاية، تخطَّ تلك الحكاية واختر غيرها؛ كل الحكايات هادئة، لكن الأطفال يختلفون.',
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
      'noAccount': 'بلا حساب',
      'noAccountBody':
          'لا تسجيل دخول ولا بريد. الحكايات التي تفتحها تبقى على جهازك.',
      'noSubBody': 'خطط أسبوعية وشهرية وسنوية، أو فتح مدى الحياة بدفعة واحدة. الإلغاء من حساب المتجر.',
      'restoreHint': 'غيّرت جهازك؟ استعد شراءك من شاشة الفتح.',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'لا حساب ولا تتبع إعلاني. الإعلان الوحيد اختياري للوالدين خلف بوابة حسابية لفتح حكاية واحدة، وهو مناسب للأطفال وغير مخصص، ولا يظهر أثناء القراءة، ويختفي مع النسخة الكاملة. ما تقرأه يبقى على جهازك.',
      'settingsReset': 'إعادة ضبط كل شيء',
      'settingsResetConfirm':
          'سيمسح هذا ما قرأته وإعداداتك على هذا الجهاز. متابعة؟',
      'settingsResetYes': 'إعادة ضبط',
      'developedBy': 'تطوير RoidNet',
      'website': 'الموقع',
      'contactWhatsapp': 'تواصل معنا عبر واتساب',
      'share': 'شارك التطبيق',
      'rate': 'قيّم التطبيق',
      'readCount_zero': 'لم تقرأ حكاية بعد',
      'readCount_one': 'قرأت حكاية واحدة',
      'readCount_two': 'قرأت حكايتين',
      'readCount_few': 'قرأت {n} حكايات',
      'readCount_many': 'قرأت {n} حكاية',
      'readCount_other': 'قرأت {n} حكاية',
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
      'readCount': 'قرأت {n} حكاية',
      // parental gate
      'gateTitle': 'للآباء فقط',
      'gateBody': 'هذا الرابط يخرج من التطبيق. أجب عن السؤال لتتابع.',
      'gateBodyPurchase': 'هذه الشاشة تفتح الشراء. أجب عن السؤال لتتابع.',
      'gatePrompt': 'كم يساوي {a} + {b}؟',
      'gatePromptMultiply': 'كم يساوي {a} × {b}؟',
      'gateHint': 'الجواب',
      'gateWrong': 'الجواب غير صحيح. حاول مرة أخرى.',
      'gateContinue': 'متابعة',
      // paywall
      'paywallTitle': 'كل الحكايات',
      'paywallSub': 'النسخة الكاملة تفتح كل الحكايات بصوتها، وتُضاف إليها حكايات جديدة، وتُخفي الإعلانات.',
      'paywallB1': 'كل الحكايات، وليست الحكايات المجانية فقط',
      'paywallB2': 'كل حكاية جديدة تُضاف لاحقًا',
      'paywallB3': 'بلا إعلانات، وكل حكاية جديدة تُضاف لاحقًا',
      'paywallCta': 'افتح كل الحكايات',
      'paywallUnavailable':
          'الخطط غير متاحة الآن. تحقق من الاتصال وحاول مجددًا.',
      'paywallRestore': 'استعادة الشراء',
      'paywallNotNow': 'ليس الآن',
      'paywallLegal': 'الاشتراكات تتجدد تلقائيًا ما لم تُلغَ قبل نهاية الفترة من إعدادات حساب المتجر، ويُخصم مبلغ التجديد من حسابك. خطة مدى الحياة دفعة واحدة بلا تجديد. يمكن استعادة الشراء من هذه الشاشة في أي وقت.',
      'paywallThanks': 'تم الفتح. شكرًا لكم!',
      'purchaseFailed': 'لم يكتمل الشراء. لم يُخصم أي مبلغ.',
      'gateBodyReward': 'هذا الإعلان للوالدين فقط، ويفتح هذه الحكاية. أجب عن السؤال لتتابع.',
      'rewardedCta': 'شاهد إعلانًا لفتح هذه الحكاية',
      'rewardedUnavailable': 'الإعلان غير متاح الآن. الحكاية ما زالت مقفلة، ويمكنك المحاولة لاحقًا.',
      'paywallBestOffer': 'العرض الأفضل',
      'planWeekly': 'أسبوعي',
      'planMonthly': 'شهري',
      'planYearly': 'سنوي',
      'planYearlyDiscount': 'سنوي مخفّض',
      'planLifetime': 'مدى الحياة',
      'planLifetimeDiscount': 'مدى الحياة مخفّض',
      'lockedTag': 'مقفلة',
      'lockedBody':
          'هذه الحكاية جزء من النسخة الكاملة، وفي التطبيق حكايات كثيرة مجانية.',
      // The one line this app also says in English, for the reader whose device
      // is in English and who has just opened an Arabic app.
      'contentLanguageNote':
          'الحكايات بالعربية، والتطبيق كذلك. لا توجد نسخة إنجليزية.',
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
/// where the noun should stand alone: 101 is قرأت ١٠١ حكاية, not واحدة.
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
