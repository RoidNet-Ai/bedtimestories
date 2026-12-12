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

  /// The first stories ship with the app: small, instant, work offline.
  static const String assetDir = 'assets/stories/audio';

  /// Everything after them is fetched once, the first time the story is
  /// opened, and kept in a small cache. Hundred stories would otherwise add
  /// hundreds of megabytes to the download. AAC in an m4a container plays on
  /// both iOS and Android, so one file serves both platforms.
  static const String remoteBaseUrl =
      'https://raw.githubusercontent.com/RoidNet-Ai/bedtimestories/main/narration/';

  /// Where downloaded clips are cached, under the app's support directory.
  static const String cacheFolder = 'narration';

  static String fileName(String storyId) => '$storyId.m4a';

  static String assetPath(String storyId) => '$assetDir/${fileName(storyId)}';

  static String remoteUrl(String storyId) => '$remoteBaseUrl${fileName(storyId)}';
}
