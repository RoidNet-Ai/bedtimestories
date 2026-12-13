/// One narrator for the whole catalogue. The voice and the delivery style live
/// here and nowhere else, so changing the storyteller is a one-line change.
class NarrationConfig {
  NarrationConfig._();

  /// The voice the user picked: warm.
  static const String voice = 'Sulafat';

  /// Modern Standard Arabic, spoken as written.
  static const String language = 'ar';

  /// Fixed delivery instruction for every clip. The words carry the emotion;
  /// the narrator stays steady, so the library sounds like one storyteller.
  static const String style =
      'Warm Arabic storyteller reading a bedtime story to a small child, '
      'Modern Standard Arabic, slow and calm, soft smile in the voice, '
      'gentle pauses between sentences, soothing rather than dramatic.';

  /// The twenty shortest stories ship with the app: a real library that works
  /// with no connection at all. The rest are downloaded once, or in bulk from
  /// the library button, and cached.
  static const String assetDir = 'assets/stories/audio';

  /// Every story now ships inside the app, so nothing is ever fetched. The
  /// download path is left in the code, dormant behind this flag, rather than
  /// deleted: it costs nothing while it is false, and a build that never
  /// touches the network is easier to prove than one with a hole cut in it.
  static const bool downloadEnabled = false;

  /// The old behaviour, kept for the record: everything not bundled was fetched
  /// once, the first time the story was opened, and kept in a cache. AAC in an m4a container
  /// plays on both iOS and Android, so one file serves both platforms.
  static const String remoteBaseUrl =
      'https://raw.githubusercontent.com/RoidNet-Ai/bedtimestories/main/narration/';

  /// Where downloaded clips are cached, under the app's support directory.
  static const String cacheFolder = 'narration';

  static String fileName(String storyId) => '$storyId.m4a';

  /// A story read in more than one clip. The speech tool refuses output over
  /// 10 MB, so a long story is rendered in parts and played as one reading:
  /// s40_1.m4a, s40_2.m4a. A story with a single clip keeps the plain
  /// s40.m4a name, so nothing that already ships has to move.
  static String partFileName(String storyId, int part) =>
      '${storyId}_$part.m4a';

  static String assetPath(String storyId) => '$assetDir/${fileName(storyId)}';

  static String remoteUrl(String storyId) => '$remoteBaseUrl${fileName(storyId)}';

  static String partAssetPath(String storyId, int part) =>
      '$assetDir/${partFileName(storyId, part)}';

  static String partRemoteUrl(String storyId, int part) =>
      '$remoteBaseUrl${partFileName(storyId, part)}';
}
