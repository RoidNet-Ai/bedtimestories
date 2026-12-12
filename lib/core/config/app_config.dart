/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.bedtimestories';
  static const String packageSuffix = 'bedtimestories';
  static const String appNameEn = 'Bedtime Stories';
  static const String appNameAr = 'حكايات قبل النوم';
  static const String developerName = 'RoidNet';

  /// Child-directed: no ads of any kind, no third-party analytics, and every
  /// external link sits behind the parental gate.
  static const bool isChildDirected = true;
  static const bool adsEnabled = false;
  static const bool isReligiousApp = false;
  static const bool isHealthApp = false;
  static const String feedbackCollection = 'feedback';

  /// Stories that stay free forever. The rest sit behind the one purchase,
  /// and only when billing keys are supplied at build time.
  static const int freeStories = 6;

  // Links (all external links carry UTM tracking).
  static String get website =>
      'https://roidnet.com/?utm_source=$packageSuffix';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static String get whatsapp =>
      'https://wa.me/963933025098?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+963 933 025 098';

  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
