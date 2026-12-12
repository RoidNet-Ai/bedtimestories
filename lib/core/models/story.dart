/// One read-aloud story. Pages are short paragraphs sized for a single screen
/// at large text, and every story ends with read-together prompts.
class Story {
  const Story({
    required this.id,
    required this.minutes,
    required this.titleAr,
    required this.titleEn,
    required this.pages,
    required this.promptsAr,
    required this.promptsEn,
  });

  final String id;
  final int minutes; // 5 or 10
  final String titleAr;
  final String titleEn;
  final List<String> pages; // Arabic, one page per screen
  final List<String> promptsAr;
  final List<String> promptsEn;

  String title(String code) => code == 'en' ? titleEn : titleAr;
  List<String> prompts(String code) => code == 'en' ? promptsEn : promptsAr;

  int get wordCount =>
      pages.fold(0, (a, p) => a + p.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length);

  factory Story.fromJson(Map<String, dynamic> j) => Story(
        id: j['id'] as String,
        minutes: j['minutes'] as int,
        titleAr: j['titleAr'] as String,
        titleEn: j['titleEn'] as String,
        pages: (j['pages'] as List).cast<String>(),
        promptsAr: (j['promptsAr'] as List).cast<String>(),
        promptsEn: (j['promptsEn'] as List).cast<String>(),
      );
}
