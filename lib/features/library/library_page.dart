import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/data/stories.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/story.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';
import '../../core/widgets/book_placeholder.dart';
import '../reader/reader_page.dart';

/// The whole shelf: picture-book covers in a grid, the Arabic title and the
/// length under each one.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key, this.initialFavoritesOnly = false});

  /// Home can send a parent straight to the shelf of stories they kept.
  final bool initialFavoritesOnly;

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  /// The shelf shows everything until a parent asks for the stories their
  /// child asks for again. One heart in the bar, no extra screen.
  late bool _favoritesOnly = widget.initialFavoritesOnly;

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final bank = ref.watch(storyBankProvider);
    final readIds = ref.watch(storiesProvider).readIds;
    final favoriteIds = ref.watch(storiesProvider).favoriteIds;
    final billing = ref.watch(billingProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(
            context.tr(_favoritesOnly ? 'favoritesOnly' : 'libraryTitle')),
        actions: [
          IconButton(
            tooltip: context.tr(
                _favoritesOnly ? 'favoritesShowAll' : 'favoritesOnly'),
            icon: Icon(_favoritesOnly
                ? Icons.favorite
                : Icons.favorite_border),
            onPressed: () =>
                setState(() => _favoritesOnly = !_favoritesOnly),
          ),
        ],
      ),
      body: bank.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (all) {
          final shown = _favoritesOnly
              ? all.where((s) => favoriteIds.contains(s.id)).toList()
              : all;
          if (shown.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 40,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('favoritesEmpty'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => setState(() => _favoritesOnly = false),
                      child: Text(context.tr('favoritesShowAll')),
                    ),
                  ],
                ),
              ),
            );
          }
          return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // A favorites shelf is not the place for the all-stories
                      // instructions, so it says what it is instead.
                      context.tr(_favoritesOnly ? 'favoritesSub' : 'librarySub'),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    // The first question a parent asks is how much is free, so
                    // the shelf answers it before they scroll.
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          context.tr('libraryFree', {
                            'n': '${all.where((s) => s.free).length}',
                            'm': '${all.length}',
                          }),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.62,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final story = shown[i];
                  final locked = storyLocked(billing, story);
                  return _BookCard(
                    story: story,
                    code: code,
                    read: readIds.contains(story.id),
                    favorite: favoriteIds.contains(story.id),
                    locked: locked,
                    onTap: () {
                      if (locked) {
                        context.push(
                          '/paywall',
                          extra: const PaywallArgs(source: 'library'),
                        );
                        return;
                      }
                      context.push('/reader', extra: ReaderArgs(story: story));
                    },
                  );
                }, childCount: shown.length),
              ),
            ),
          ],
        );
        },
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.story,
    required this.code,
    required this.read,
    required this.favorite,
    required this.locked,
    required this.onTap,
  });

  final Story story;
  final String code;
  final bool read;
  final bool favorite;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                CoverArt(cover: story.cover, radius: 24, dimmed: locked),
                if (favorite)
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.black.withValues(alpha: 0.4),
                      child: const Icon(
                        Icons.favorite,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                if (locked)
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: Semantics(
                      label: 'مقفل',
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                        child: const Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                else if (read)
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.black.withValues(alpha: 0.4),
                      child: const Icon(
                        Icons.check,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            story.title(code),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          Text(
            context.tr('minutesShort', {'n': '${story.lengthMinutes}'}),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
