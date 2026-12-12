import 'package:material_ui/material_ui.dart';

/// String table. All user-facing text goes through here.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['ar']!)[key] ?? _table['ar']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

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
      'welcomeSub': 'اختر خمس دقائق أو عشرًا، وتفتح لك حكاية واحدة بخط كبير تقرأها لطفلك بصوت عالٍ. لا شيء آخر.',
      'welcomeB1': 'حكايات مكتوبة لهذا التطبيق، بلا شخصيات من قصص معروفة',
      'welcomeB2': 'خط كبير يُقرأ في ضوء خفيف',
      'welcomeB3': 'في النهاية: أسئلة تقرأها وتتحدثان عنها معًا',
      'onboardingDone': 'لنبدأ',
      // home
      'homeKicker': 'حكاية الليلة',
      'homeSub': 'كم دقيقة لديك الآن؟',
      'pickFive': '٥ دقائق',
      'pickTen': '١٠ دقائق',
      'pickHint': 'تفتح الحكاية مباشرة، وبخط كبير.',
      'libraryLink': 'كل الحكايات',
      'storiesCount': '{n} حكاية',
      'minutesShort': '{n} دقائق',
      // reader
      'pageOf': '{i} من {n}',
      'endTitle': 'النهاية',
      'promptsTitle': 'تحدّثا عنها معًا',
      'anotherStory': 'حكاية أخرى',
      'readAgain': 'اقرأها مرة أخرى',
      'doneHome': 'تم',
      // library
      'libraryTitle': 'كل الحكايات',
      'librarySub': 'اختر حكاية بنفسك. الحكايات التي قرأتها سابقًا معلّمة.',
      'readTag': 'قُرئت',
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
      'readCount': 'قرأت {n} حكاية',
      // parental gate
      'gateTitle': 'للآباء فقط',
      'gateBody': 'هذا الرابط يخرج من التطبيق. أجب عن السؤال لتتابع.',
      'gatePrompt': 'كم يساوي {a} + {b}؟',
      'gateHint': 'الجواب',
      'gateWrong': 'الجواب غير صحيح. حاول مرة أخرى.',
      'gateContinue': 'متابعة',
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
      'welcomeSub': 'Pick five minutes or ten, and one story opens in large text for you to read aloud. Nothing else.',
      'welcomeB1': 'Stories written for this app, with no borrowed characters',
      'welcomeB2': 'Large text you can read in dim light',
      'welcomeB3': 'At the end: questions to talk about together',
      'onboardingDone': 'Start',
      'homeKicker': 'Tonight\'s story',
      'homeSub': 'How many minutes do you have?',
      'pickFive': '5 minutes',
      'pickTen': '10 minutes',
      'pickHint': 'The story opens straight away, in large text.',
      'libraryLink': 'All stories',
      'storiesCount': '{n} stories',
      'minutesShort': '{n} min',
      'pageOf': '{i} of {n}',
      'endTitle': 'The end',
      'promptsTitle': 'Talk about it together',
      'anotherStory': 'Another story',
      'readAgain': 'Read it again',
      'doneHome': 'Done',
      'libraryTitle': 'All stories',
      'librarySub': 'Pick one yourself. Stories you have opened are marked.',
      'readTag': 'Read',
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
      'readCount': '{n} stories read',
      'gateTitle': 'For parents',
      'gateBody': 'This link leaves the app. Answer the question to continue.',
      'gatePrompt': 'What is {a} + {b}?',
      'gateHint': 'Answer',
      'gateWrong': 'That is not right. Try again.',
      'gateContinue': 'Continue',
    },
  };
}

extension Tr on BuildContext {
  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);
}
