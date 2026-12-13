/// One read-aloud story. Pages are short paragraphs sized for a single screen
/// at large text, and every story ends with read-together prompts.
class Story {
  const Story({
    required this.id,
    required this.writingTargetMinutes,
    required this.titleAr,
    required this.titleEn,
    required this.pages,
    this.pagesEn = const [],
    required this.promptsAr,
    required this.promptsEn,
    this.cover,
    this.scenes = const <String>[],
    this.ageBand = '5-7',
    this.theme = 'family',
    this.moralAr = '',
    this.moralEn = '',
    this.free = false,
    this.audioSeconds,
    this.audioParts = 1,
    this.audioPartSeconds = const <int>[],
  });

  final String id;

  /// The writing target the story was drafted to: 5 or 10 minutes of read-aloud
  /// text. This is not a promise to the reader. The number a parent sees is
  /// [lengthMinutes], which is derived from the clip that actually plays, and
  /// the two disagree on most of the bank by design: one describes the writing,
  /// the other describes what they get.
  final int writingTargetMinutes;
  final String titleAr;
  final String titleEn;
  final List<String> pages; // Arabic, one page per screen

  /// The same pages in English, one for one and in the same order. Empty when
  /// the story has not been translated yet, and the reader falls back to the
  /// Arabic rather than showing an English title over an Arabic page.
  final List<String> pagesEn;

  /// What the reader prints for this language.
  List<String> pagesIn(String code) =>
      code == 'en' && pagesEn.length == pages.length ? pagesEn : pages;
  final List<String> promptsAr;
  final List<String> promptsEn;

  /// Bundled illustrations, if this story has them yet.
  final String? cover;
  final List<String> scenes;

  /// '3-5', '5-7' or '7-9'. The library groups by this.
  final String ageBand;

  /// One of the catalogue themes (animals, kindness, honesty, courage, family,
  /// patience, sharing, nature, going-to-sleep, heritage).
  final String theme;

  /// The story's one moral, a single line, shown at the end.
  final String moralAr;
  final String moralEn;

  /// Part of the free set: open to everyone, forever, and the stories a parent
  /// judges the app by. Everything else needs the one purchase.
  final bool free;

  /// The real length of this story's narration, in seconds, read from the clip
  /// by scripts/audio_lengths.py. Null only if a story has no clip at all.
  final int? audioSeconds;

  /// How many clips this story's narration is split into. One for almost every
  /// story. A long story is rendered in parts because the speech tool refuses
  /// output over 10 MB, and the reader plays the parts in order as one reading.
  final int audioParts;

  /// How long each of those clips is, in play order, from the same manifest.
  /// Empty for a story with no clip. The reader sums these to show one story
  /// clock instead of the current clip's own, which is what the player reports
  /// and what a parent must not be shown halfway through a story.
  final List<int> audioPartSeconds;

  /// What the shelf says: the length of the thing that plays when you tap it,
  /// to the nearest minute. The band is a fallback for a story with no clip.
  int get lengthMinutes =>
      audioSeconds == null
          ? writingTargetMinutes
          : ((audioSeconds! + 30) ~/ 60);

  Story withAudio(int? seconds,
          {int parts = 1, List<int> partSeconds = const <int>[]}) =>
      Story(
        id: id,
        writingTargetMinutes: writingTargetMinutes,
        titleAr: titleAr,
        titleEn: titleEn,
        pages: pages,
        pagesEn: pagesEn,
        promptsAr: promptsAr,
        promptsEn: promptsEn,
        cover: cover,
        scenes: scenes,
        ageBand: ageBand,
        theme: theme,
        moralAr: moralAr,
        moralEn: moralEn,
        free: free,
        audioSeconds: seconds,
        audioParts: parts,
        audioPartSeconds: partSeconds,
      );

  String moral(String code) => code == 'en' ? moralEn : moralAr;

  String title(String code) => code == 'en' ? titleEn : titleAr;
  List<String> prompts(String code) => code == 'en' ? promptsEn : promptsAr;

  /// The scene that belongs above page [index], if any: one illustration every
  /// three pages, so the text stays the point.
  String? sceneFor(int index) {
    if (scenes.isEmpty) return null;
    if (index % 3 != 0) return null;
    final slot = index ~/ 3;
    return slot < scenes.length ? scenes[slot] : null;
  }

  int get wordCount =>
      pages.fold(0, (a, p) => a + p.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length);

  factory Story.fromJson(Map<String, dynamic> j) => Story(
        id: j['id'] as String,
        writingTargetMinutes: j['writingTargetMinutes'] as int,
        titleAr: j['titleAr'] as String,
        titleEn: j['titleEn'] as String,
        pages: (j['pages'] as List).cast<String>(),
        pagesEn: ((j['pagesEn'] as List?) ?? const []).cast<String>(),
        promptsAr: (j['promptsAr'] as List).cast<String>(),
        promptsEn: (j['promptsEn'] as List).cast<String>(),
        ageBand: j['ageBand'] as String? ?? '5-7',
        theme: j['theme'] as String? ?? 'family',
        moralAr: j['moralAr'] as String? ?? '',
        moralEn: j['moralEn'] as String? ?? '',
        free: j['free'] as bool? ?? false,
        cover: (j['art'] as Map<String, dynamic>?)?['cover'] as String?,
        scenes: ((j['art'] as Map<String, dynamic>?)?['scenes'] as List?)
                ?.cast<String>() ??
            const <String>[],
      );
}
