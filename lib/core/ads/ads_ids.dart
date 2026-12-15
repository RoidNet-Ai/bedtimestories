/// Ad unit identifiers for this app, and the one rule that decides whether an
/// id may be used at all.
///
/// The ids arrive at build time (`--dart-define=ADMOB_BANNER_HOME_ANDROID=...`
/// and `ADMOB_BANNER_LIBRARY_ANDROID=...`). They are not secrets: an ad unit id
/// ships inside every build that shows the unit. They are read here, in one
/// place, so a build with no ids, a half-filled id, or Google's sample
/// publisher can never show an ad and can never earn on the owner's account by
/// accident.
class AdsIds {
  AdsIds._();

  static const String homeBanner =
      String.fromEnvironment('ADMOB_BANNER_HOME_ANDROID');
  static const String libraryBanner =
      String.fromEnvironment('ADMOB_BANNER_LIBRARY_ANDROID');

  /// Google's sample publisher. Its units serve test ads and earn nothing, so
  /// they are treated exactly like an empty id.
  static const String samplePublisher = 'ca-app-pub-3940256099942544';

  /// A unit id is usable only in the real form AdMob issues:
  /// `ca-app-pub-<publisher digits>/<unit digits>`, and never the sample
  /// publisher and never an obvious placeholder.
  static bool usable(String id) {
    final value = id.trim();
    if (value.isEmpty) return false;
    if (value.startsWith(samplePublisher)) return false;
    final upper = value.toUpperCase();
    if (upper.contains('PLACEHOLDER') ||
        upper.contains('XXXX') ||
        upper.contains('YOUR_') ||
        upper.contains('TODO')) {
      return false;
    }
    final parts = value.split('/');
    if (parts.length != 2) return false;
    if (!parts[0].startsWith('ca-app-pub-')) return false;
    if (!RegExp(r'^\d{6,}$').hasMatch(parts[1])) return false;
    return true;
  }

  /// True when at least one placement can show an ad.
  static bool get anyUsable => usable(homeBanner) || usable(libraryBanner);
}
