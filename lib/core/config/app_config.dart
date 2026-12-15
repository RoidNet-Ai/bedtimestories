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

  /// Child-directed: the only ad is a parent-chosen rewarded ad behind the
  /// parental gate (child-directed treatment, G cap, non-personalised, no
  /// advertising id); no banner on any screen a child sees, no analytics,
  /// and every external link sits behind the parental gate.
  static const bool isChildDirected = true;
  static const bool isReligiousApp = false;
  static const bool isHealthApp = false;
  static const String feedbackCollection = 'feedback';

  /// The free set is data, not a count: each story carries its own `free`
  /// flag in assets/stories/stories.json, so free stories stay free forever
  /// and a locked one is never a leftover at the end of the list.

  // Links (all external links carry UTM tracking).
  static String get website => 'https://roidnet.com/?utm_source=$packageSuffix';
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
  static const String contactPhone = '+905510185488';

  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
