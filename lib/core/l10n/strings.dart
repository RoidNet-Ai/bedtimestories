import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// String table. All user-facing text goes through here.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['ar']!)[key] ?? _table['ar']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return d(value);
  }

  /// A string that carries a count, in the form this language needs for that
  /// number. Falls back to the plain key when a form has not been written.
  String tn(String key, int n, [Map<String, String> args = const {}]) {
    final form = code == 'ar' ? arCountForm(n) : (n == 1 ? 'one' : 'other');
    final formed = '${key}_$form';
    return t(has(formed) ? formed : key, {...args, 'n': '$n'});
  }

  /// True when the table has [key], in this locale.
  bool has(String key) => (_table[code] ?? _table['ar']!).containsKey(key);

  /// A numeral the user will read. Arabic UI shows Arabic-Indic digits.
  String d(String value) => code == 'ar' ? arabicDigits(value) : value;

  /// The Arabic table, for the guard test that keeps Latin digits out of it.
  static Map<String, String> get arabicTable => _table['ar']!;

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
      'offlineBody': 'نزّل بقية الحكايات مرّة واحدة، لتقرأها في الطائرة أو حيث لا شبكة.',
      'offlineDownload': 'نزّل الباقي',
      'offlineDownloading': 'ينزل {n} من {m}',
      'offlineReady': 'كل الحكايات جاهزة للقراءة بلا إنترنت',
      'offlineFailed': 'تعذّر تنزيل بعض الحكايات. جرّب مرّة أخرى حين تعود الشبكة.',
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
      'favoritesSub':
          'الحكايات التي وضعت قلبًا عليها. اضغط القلب داخل الحكاية لإزالتها من هنا.',
      'audioLength': 'مدة الحكاية',
      'playNarration': 'تشغيل الحكاية',
      'pauseNarration': 'إيقاف الحكاية مؤقتًا',
      'favoritesShowAll': 'كل الحكايات',
      'favoritesEmpty':
          'لا حكاية في المفضلة بعد. اضغط القلب داخل أي حكاية لتعود إليها بسرعة.',
      'favoriteAdd': 'أضف إلى المفضلة',
      'favoriteRemove': 'أزل من المفضلة',
      // disclaimer
      'disclaimerTitle': 'قبل أن نبدأ',
      'disclaimerBody': 'حكايات هذا التطبيق مكتوبة خصيصًا له، ولا تعتمد على قصص منشورة أو شخصيات لأحد آخر.\n\nالتطبيق أداة قراءة للوالدين: يقرأ الوالد الحكاية بصوت عالٍ لطفله. لا يحتوي التطبيق على إعلانات، ولا يجمع أي بيانات، ولا يفتح أي رابط خارجي دون سؤال حسابي بسيط يمنع الأطفال من الضغط عليه.\n\nالأسئلة في نهاية كل حكاية ليست اختبارًا، بل بداية حديث.\n\nإن كان طفلك يخاف من شيء في حكاية، تخطَّ تلك الحكاية واختر غيرها؛ كل الحكايات هادئة، لكن الأطفال يختلفون.',
      'disclaimerAccept': 'فهمت',
      // settings
      'settingsTitle': 'الإعدادات',
      'settingsTheme': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'settingsLanguage': 'اللغة',
      'langSystem': 'لغة الجهاز',
      'settingsText': 'حجم الخط في الحكاية',
      'textNormal': 'عادي',
      'textLarge': 'كبير',
      'textLarger': 'أكبر',
      'settingsAbout': 'حول التطبيق',
      'noAccount': 'بلا حساب، وبلا اشتراك',
      'noAccountBody': 'لا تسجيل دخول ولا بريد. الحكايات التي تفتحها تبقى على جهازك.',
      'noSubBody': 'دفعة واحدة، لا اشتراك شهري، ولا شيء تلغيه.',
      'restoreHint': 'غيّرت جهازك؟ استعد شراءك من شاشة الفتح.',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'لا يجمع التطبيق أي بيانات ولا يرسل شيئًا. لا حساب، ولا إعلانات، ولا تتبع. ما تقرأه يبقى على جهازك.',
      'settingsReset': 'إعادة ضبط كل شيء',
      'settingsResetConfirm': 'سيمسح هذا ما قرأته وإعداداتك على هذا الجهاز. متابعة؟',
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
      'gatePrompt': 'كم يساوي {a} + {b}؟',
      'gateHint': 'الجواب',
      'gateWrong': 'الجواب غير صحيح. حاول مرة أخرى.',
      'gateContinue': 'متابعة',
      // paywall
      'paywallTitle': 'كل الحكايات',
      'paywallSub': 'قرأت أول الحكايات. النسخة الكاملة تفتح كل الحكايات، وتُضاف إليها حكايات جديدة، بلا إعلانات أبدًا.',
      'paywallB1': 'كل الحكايات، وليست الحكايات المجانية فقط',
      'paywallB2': 'كل حكاية جديدة تُضاف لاحقًا',
      'paywallB3': 'بلا إعلانات، وبلا جمع بيانات',
      'paywallCta': 'افتح كل الحكايات',
      'paywallUnavailable': 'الخطط غير متاحة الآن. تحقق من الاتصال وحاول مجددًا.',
      'paywallRestore': 'استعادة الشراء',
      'paywallNotNow': 'ليس الآن',
      'paywallLegal': 'دفعة واحدة، بلا تجديد. يُخصم المبلغ من حساب المتجر مرة واحدة، ويمكن استعادة الشراء من هذه الشاشة في أي وقت.',
      'paywallThanks': 'تم الفتح. شكرًا لكم!',
      'purchaseFailed': 'لم يكتمل الشراء. لم يُخصم أي مبلغ.',
      'lockedTag': 'مقفلة',
      'lockedBody': 'هذه الحكاية جزء من النسخة الكاملة، وفي التطبيق حكايات كثيرة مجانية.',
    },
    'en': {
      'appName': 'Bedtime Stories',
      'tabTonight': 'Tonight',
      'tabLibrary': 'Stories',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',
      'back': 'Back',
      'next': 'Next',
      'cancel': 'Cancel',
      'ok': 'OK',
      'close': 'Close',
      'retry': 'Retry',
      'welcomeTitle': 'One story, every night',
      'welcomeSub': 'Pick a story for the time you have, and one story opens in large text for you to read aloud. Nothing else.',
      'welcomeB1': 'Stories written for this app, with no borrowed characters',
      'welcomeB2': 'Large text you can read in dim light',
      'welcomeB3': 'At the end: questions to talk about together',
      'onboardingDone': 'Start',
      'homeKicker': 'Tonight\'s story',
      'homeSub': 'How many minutes do you have?',
      'pickHint': 'The story opens straight away, in large text.',
      'libraryLink': 'All stories',
      'storiesCount': '{n} stories',
      'minutesShort': '{n} min',
      'pageOf': '{i} of {n}',
      'audioLoading': 'Loading the audio',
      'audioUnavailable': 'The recording would not play',
      'audioNone': 'This story has no recording yet',
      'fromStart': 'From the start',
      'endTitle': 'The end',
      'promptsTitle': 'Talk about it together',
      'moralTitle': 'The moral',
      'filterAll': 'All',
      'ageLabel': 'Ages {n}',
      'anotherStory': 'Another story',
      'readAgain': 'Read it again',
      'doneHome': 'Done',
      'libraryTitle': 'All stories',
      'offlineTitle': 'Read with no connection',
      'offlineBody': 'Download the rest once, to read on a plane or anywhere '
          'without a signal.',
      'offlineDownload': 'Download the rest',
      'offlineDownloading': 'Downloading {n} of {m}',
      'offlineReady': 'Every story is ready offline',
      'offlineFailed': 'Some stories could not be downloaded. Try again when '
          'the connection is back.',
      'offlineReadyMark': 'Ready offline',
      'filterAge': 'Age',
      'ageAll': 'All ages',
      'age35': 'Ages 3 to 5',
      'age57': 'Ages 5 to 7',
      'age79': 'Ages 7 to 9',
      'filterTheme': 'Theme',
      'themeAll': 'All themes',
      'theme_courage': 'Courage',
      'theme_kindness': 'Kindness',
      'theme_going-to-sleep': 'Bedtime',
      'theme_nature': 'Nature',
      'theme_family': 'Family',
      'theme_patience': 'Patience',
      'theme_sharing': 'Sharing',
      'theme_animals': 'Animals',
      'theme_honesty': 'Honesty',
      'theme_heritage': 'Heritage',
      'filterEmpty': 'No story matches that filter. Try another age or theme.',
      'librarySub': 'Pick one yourself. Stories you have opened are marked.',
      'libraryFree': '{n} of {m} stories are free, forever.',
      'readTag': 'Read',
      'favoritesOnly': 'Favorites only',
      'favoritesLink': 'Favorites ({n})',
      'favoritesSub':
          'The stories you have hearted. Tap the heart inside a story to take it off this shelf.',
      'audioLength': 'Story length',
      'playNarration': 'Play the story',
      'pauseNarration': 'Pause the story',
      'favoritesShowAll': 'All stories',
      'favoritesEmpty':
          'No favorites yet. Tap the heart inside any story to keep it close.',
      'favoriteAdd': 'Add to favorites',
      'favoriteRemove': 'Remove from favorites',
      'disclaimerTitle': 'Before we start',
      'disclaimerBody': 'The stories in this app were written for it. They do not adapt any published story and do not use anyone else\'s characters.\n\nThe app is a reading tool for parents: the adult reads the story aloud to the child. There are no ads, the app collects no data, and no external link opens without a simple arithmetic question that a child cannot pass.\n\nThe questions at the end of each story are not a test, they are a way to start talking.\n\nIf your child finds something in a story frightening, skip that story and pick another. Every story here is gentle, but children differ.',
      'disclaimerAccept': 'I understand',
      'settingsTitle': 'Settings',
      'settingsTheme': 'Appearance',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsLanguage': 'Language',
      'langSystem': 'Device language',
      'settingsText': 'Story text size',
      'textNormal': 'Normal',
      'textLarge': 'Large',
      'textLarger': 'Largest',
      'settingsAbout': 'About',
      'noAccount': 'No account, no subscription',
      'noAccountBody': 'No sign-in and no email. The stories you unlock stay on this device.',
      'noSubBody': 'One payment, no monthly plan, nothing to cancel.',
      'restoreHint': 'Changed device? Restore your purchase from the unlock screen.',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody': 'The app collects nothing and sends nothing. No account, no ads, no tracking. What you read stays on this device.',
      'settingsReset': 'Reset everything',
      'settingsResetConfirm': 'This clears what you have read and your settings on this device. Continue?',
      'settingsResetYes': 'Reset',
      'developedBy': 'Developed by RoidNet',
      'website': 'Website',
      'contactWhatsapp': 'Contact us on WhatsApp',
      'share': 'Share the app',
      'rate': 'Rate the app',
      'readCount_zero': 'No stories read yet',
      'readCount_one': 'One story read',
      'readCount_two': 'Two stories read',
      'readCount_few': '{n} stories read',
      'readCount_many': '{n} stories read',
      'readCount_other': '{n} stories read',
      'minutesShort_one': '1 min',
      'minutesShort_two': '2 min',
      'minutesShort_few': '{n} min',
      'minutesShort_many': '{n} min',
      'minutesShort_other': '{n} min',
      'libraryFree_one': 'One story of {m} is free, forever.',
      'libraryFree_two': 'Two stories of {m} are free, forever.',
      'libraryFree_few': '{n} of {m} stories are free, forever.',
      'libraryFree_many': '{n} of {m} stories are free, forever.',
      'libraryFree_other': '{n} of {m} stories are free, forever.',
      'readCount': '{n} stories read',
      'gateTitle': 'For parents',
      'gateBody': 'This link leaves the app. Answer the question to continue.',
      'gatePrompt': 'What is {a} + {b}?',
      'gateHint': 'Answer',
      'gateWrong': 'That is not right. Try again.',
      'gateContinue': 'Continue',
      'paywallTitle': 'Every story',
      'paywallSub': 'You have read the first stories. The full version opens the whole bank, and new stories are added to it, with no ads ever.',
      'paywallB1': 'Every story, not only the free ones',
      'paywallB2': 'Every story added later',
      'paywallB3': 'No ads, no data collected',
      'paywallCta': 'Unlock every story',
      'paywallUnavailable': 'Plans are not available right now. Check your connection and try again.',
      'paywallRestore': 'Restore purchase',
      'paywallNotNow': 'Not now',
      'paywallLegal': 'One payment, no renewal. The store charges once, and you can restore the purchase from this screen at any time.',
      'paywallThanks': 'Unlocked. Thank you!',
      'purchaseFailed': 'The purchase did not complete. You were not charged.',
      'lockedTag': 'Locked',
      'lockedBody': 'This story is part of the full version. Many stories in the app '
          'are free.',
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
