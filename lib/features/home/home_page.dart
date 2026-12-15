import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/data/stories.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/story.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/book_placeholder.dart';
import '../reader/reader_page.dart';

/// Tonight, as a child's bookshelf: the question on an illustration, then two
/// shelves of picture-book covers. One decision: how long is the story tonight.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, int minutes) async {
    final all = ref.read(storyBankProvider).asData?.value;
    if (all == null) return;
    final billing = ref.read(billingProvider);
    // Tonight's pick is always a story this parent can actually open:
    // free, rewarded-unlocked, or everything for a subscriber.
    final pool = all.where((s) => !storyLocked(billing, s)).toList();
    final story = pickStory(pool, ref.read(storiesProvider).readIds, minutes);
    await context.push('/reader', extra: ReaderArgs(story: story));
  }

  /// The two big pick buttons answer by the story's target length
  /// (5 or 10 minutes), the choice a parent actually makes at bedtime.
  Future<void> _openTarget(
      BuildContext context, WidgetRef ref, int targetMinutes) async {
    final all = ref.read(storyBankProvider).asData?.value;
    if (all == null) return;
    final billing = ref.read(billingProvider);
    final pool = all
        .where((s) =>
            !storyLocked(billing, s) &&
            s.writingTargetMinutes == targetMinutes)
        .toList();
    if (pool.isEmpty) return;
    final readIds = ref.read(storiesProvider).readIds;
    final unread = pool.where((s) => !readIds.contains(s.id)).toList();
    final choices = unread.isEmpty ? pool : unread;
    final story = choices[DateTime.now().day % choices.length];
    await context.push('/reader', extra: ReaderArgs(story: story));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final bank = ref.watch(storyBankProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final readIds = ref.watch(storiesProvider).readIds;
    final favoriteIds = ref.watch(storiesProvider).favoriteIds;
    final billing = ref.watch(billingProvider);
    return Scaffold(
      body: bank.when(
        loading: () => const _MoonLoading(),
        error: (_, _) => const _MoonLoading(),
        data: (all) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _Hero(
                minutesQuestion: context.tr('homeSub'),
                kicker: context.tr('homeKicker'),
              ),
            ),
            // One tap answers the hero question: pick a length, a story opens.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 6),
                child: Row(
                  children: [
                    for (final minutes in const [5, 10]) ...[
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: () =>
                              _openTarget(context, ref, minutes),
                          child: Text(context.trn('minutesShort', minutes)),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                  ],
                ),
              ),
            ),
            // A shelf nobody can find is a feature that does not exist, and
            // one at the very bottom of six shelves is barely findable, so the
            // kept stories get a way in at the top.
            if (favoriteIds.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => context.go('/library?favorites=1'),
                      icon: const Icon(Icons.favorite, size: 18),
                      label: Text(
                        context.tr('favoritesLink', {
                          'n': '${favoriteIds.length}',
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            // The shelves are the real lengths in the bank, shortest first, so
            // the question above them is answered by the clips themselves.
            for (final minutes
                in (all.map((s) => s.lengthMinutes).toSet().toList()..sort()))
              SliverToBoxAdapter(
                child: _Shelf(
                  label: context.trn('minutesShort', minutes),
                  stories: all
                      .where((s) => s.lengthMinutes == minutes)
                      .toList(),
                  code: code,
                  readIds: readIds,
                  dark: dark,
                  isLocked: (s) => storyLocked(billing, s),
                  onOpenStory: (s) =>
                      context.push('/reader', extra: ReaderArgs(story: s)),
                  // A locked cover opens the locked screen, not the story and
                  // not the store: the parent chooses rewarded or paywall
                  // there, each behind the parental gate.
                  onLockedStory: (s) =>
                      context.push('/reader', extra: ReaderArgs(story: s)),
                  onPick: () => _open(context, ref, minutes),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                child: TextButton(
                  onPressed: () => context.go('/library'),
                  child: Text(context.tr('libraryLink')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.minutesQuestion, required this.kicker});
  final String minutesQuestion;
  final String kicker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        // The card takes the picture's own 16:9 shape, so the hero is never
        // cropped: what the illustrator drew is what the parent sees.
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/art/hero.webp', fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.indigoDeep.withValues(alpha: 0.18),
                      AppColors.indigoDeep.withValues(alpha: 0.88),
                    ],
                    stops: const [0.32, 0.58, 1],
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      kicker,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.moonlight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      minutesQuestion,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.cream,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({
    required this.label,
    required this.stories,
    required this.code,
    required this.readIds,
    required this.dark,
    required this.isLocked,
    required this.onOpenStory,
    required this.onLockedStory,
    required this.onPick,
  });

  final String label;
  final List<Story> stories;
  final String code;
  final List<String> readIds;
  final bool dark;
  final bool Function(Story) isLocked;
  final void Function(Story) onOpenStory;
  final void Function(Story) onLockedStory;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 0, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, end: 24),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPick,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: dark ? AppColors.moonlight : AppColors.plum,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: dark ? AppColors.moonlight : AppColors.plum,
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            height: 208,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              itemCount: stories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final story = stories[i];
                final locked = isLocked(story);
                return _CoverCard(
                  story: story,
                  code: code,
                  read: readIds.contains(story.id),
                  locked: locked,
                  onTap: () =>
                      locked ? onLockedStory(story) : onOpenStory(story),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, end: 24),
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: dark ? AppColors.indigoSoft : const Color(0xFFD9C6A2),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverCard extends StatelessWidget {
  const _CoverCard({
    required this.story,
    required this.code,
    required this.read,
    required this.locked,
    required this.onTap,
  });

  /// One cover size for every story, illustrated or not, so a shelf is a row
  /// of equal books rather than a broken line.
  static const double width = 116;
  static const double coverHeight = 145;

  final Story story;
  final String code;
  final bool read;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: width,
              height: coverHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverArt(cover: story.cover, radius: 18, dimmed: locked),
                  if (locked)
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: Colors.black.withValues(alpha: 0.5),
                        child: const Icon(
                          Icons.lock_outline,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // The shelf above already says how long these are, so the card
            // spends its second line on nothing. In the library, where there
            // are no headings, the card still states the length itself.
            Text(
              latinDigits(story.title(code)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoonLoading extends StatelessWidget {
  const _MoonLoading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/art/moon.webp', width: 150, height: 150),
          const SizedBox(height: 14),
          Text(
            context.tr('homeKicker'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
