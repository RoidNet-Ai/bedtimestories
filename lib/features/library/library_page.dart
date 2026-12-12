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
class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final bank = ref.watch(storyBankProvider);
    final readIds = ref.watch(storiesProvider).readIds;
    final billing = ref.watch(billingProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('libraryTitle'))),
      body: bank.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (all) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('librarySub'),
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
                  final story = all[i];
                  final locked = storyLocked(billing, story);
                  return _BookCard(
                    story: story,
                    code: code,
                    read: readIds.contains(story.id),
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
                }, childCount: all.length),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.story,
    required this.code,
    required this.read,
    required this.locked,
    required this.onTap,
  });

  final Story story;
  final String code;
  final bool read;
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
            context.tr('minutesShort', {'n': '${story.minutes}'}),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
