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

  /// Bundled audio for a story id, preferring the AAC file on iOS, which
  /// cannot decode Ogg/Opus.
  static String oggPath(String storyId) => 'assets/stories/audio/$storyId.ogg';
  static String m4aPath(String storyId) => 'assets/stories/audio/$storyId.m4a';
}
