import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The cover slot for a story that has no illustration yet: a soft paper
/// cover with the app's moon motif, so the shelf still reads as books.
class BookPlaceholder extends StatelessWidget {
  const BookPlaceholder({super.key, this.radius = 24});
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = dark ? AppColors.moonlight : AppColors.plum;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF252B4E), Color(0xFF1A1E38)]
              : const [Color(0xFFF6EBD4), Color(0xFFEADCC0)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.nightlight_round,
                size: 26, color: tint.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            Icon(Icons.auto_stories_outlined,
                size: 16, color: tint.withValues(alpha: 0.35)),
          ],
        ),
      ),
    );
  }
}

/// One cover, whatever the story has: a real illustration or the placeholder.
/// Both fill the same box with the same rounded outline, so a shelf row and
/// the library grid never show tiles of different sizes.
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.cover,
    this.radius = 22,
    this.dimmed = false,
  });
  final String? cover;
  final double radius;

  /// A locked story keeps its cover, dimmed: the parent still sees what the
  /// story looks like and can read its title, but knows it is not open yet.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = dark ? AppColors.moonlight : AppColors.plum;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Opacity(
            opacity: dimmed ? 0.45 : 1,
            child: cover == null
                ? BookPlaceholder(radius: radius)
                : Image.asset(cover!, fit: BoxFit.cover),
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: tint.withValues(alpha: 0.22)),
            ),
          ),
        ),
      ],
    );
  }
}
