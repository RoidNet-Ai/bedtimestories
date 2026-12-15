import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/ad_widgets.dart';
import '../../core/ads/rewarded.dart';
import '../../core/billing/billing.dart';
import '../../core/audio/offline_pack.dart';
import '../../core/data/stories.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/story.dart';
import '../../core/state/app_state.dart';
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

  /// A shelf of thirty-seven is past the size where a parent can scan it, and
  /// the data already says who each story is for: an age band and a theme.
  /// Null means every story, which is what the shelf opens on.
  String? _ageBand;
  String? _themePicked;

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final bank = ref.watch(storyBankProvider);
    final readIds = ref.watch(storiesProvider).readIds;
    final favoriteIds = ref.watch(storiesProvider).favoriteIds;
    final billing = ref.watch(billingProvider);
    final offline = ref.watch(offlinePackProvider);
    // A stat of every clip, once, when the shelf is first built. It reads the
    // device only: nothing is fetched until a parent presses the button.
    bank.whenData((stories) {
      if (offline.scanning) {
        // Offline readiness is about stories this parent can open; paid
        // audio is never fetched or counted for a non-subscriber.
        final unlocked =
            stories.where((s) => !storyLocked(billing, s)).toList();
        Future<void>.microtask(
          () => ref.read(offlinePackProvider.notifier).scan(unlocked),
        );
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(_favoritesOnly ? 'favoritesOnly' : 'libraryTitle'),
        ),
        actions: [
          IconButton(
            tooltip: context.tr(
              _favoritesOnly ? 'favoritesShowAll' : 'favoritesOnly',
            ),
            icon: Icon(_favoritesOnly ? Icons.favorite : Icons.favorite_border),
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
          ),
        ],
      ),
      body: bank.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (all) {
          final freeCount = all.where((s) => s.free).length;
          final shelved = _favoritesOnly
              ? all.where((s) => favoriteIds.contains(s.id)).toList()
              : all;
          final shown = shelved
              .where(
                (s) =>
                    (_ageBand == null || s.ageBand == _ageBand) &&
                    (_themePicked == null || s.theme == _themePicked),
              )
              .toList();
          if (shown.isEmpty) {
            if (shelved.isNotEmpty) {
              // The shelf has stories, the filter does not match them.
              return Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 40,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.tr('filterEmpty'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => setState(() {
                          _ageBand = null;
                          _themePicked = null;
                        }),
                        child: Text(context.tr('themeAll')),
                      ),
                    ],
                  ),
                ),
              );
            }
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
                        context.tr(
                          _favoritesOnly ? 'favoritesSub' : 'librarySub',
                        ),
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
                            context.trn('libraryFree', freeCount, {
                              'm': '${all.length}',
                            }),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      // Rewarded entry, visible before the free stories run
                      // out: one ad opens one locked story.
                      if (!billing.pro &&
                          all.any((s) => storyLocked(billing, s))) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            icon: const Icon(
                                Icons.ondemand_video_outlined),
                            label: Text(context.tr('rewardedEntry')),
                            onPressed: () {
                              final locked = all.firstWhere(
                                  (s) => storyLocked(billing, s));
                              showRewardedUnlock(context, ref, locked.id);
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _FilterRow(
                        label: context.tr('filterAge'),
                        values: _ages(all),
                        all: context.tr('ageAll'),
                        selected: _ageBand,
                        labelFor: (v) => context.tr(_ageKey(v)),
                        onPick: (v) => setState(() => _ageBand = v),
                      ),
                      const SizedBox(height: 6),
                      _FilterRow(
                        label: context.tr('filterTheme'),
                        values: _themes(all),
                        all: context.tr('themeAll'),
                        selected: _themePicked,
                        labelFor: (v) => context.tr(_themeKey(v)),
                        onPick: (v) => setState(() => _themePicked = v),
                      ),
                    ],
                  ),
                ),
              ),
              if (!_favoritesOnly)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: _OfflineRow(
                      state: offline,
                      // Only stories this parent can open are downloaded:
                      // paid audio is never fetched for a non-subscriber.
                      onDownload: () => ref
                          .read(offlinePackProvider.notifier)
                          .downloadRest(all
                              .where((s) => !storyLocked(billing, s))
                              .toList()),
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
                    // Native ad in the list, labelled, every eighth slot.
                    if (!billing.pro && i > 0 && i % 8 == 7) {
                      return const NativeAdWidget();
                    }
                    final storyIndex = billing.pro
                        ? i
                        : i - (i ~/ 8);
                    if (storyIndex >= shown.length) {
                      return const SizedBox.shrink();
                    }
                    final story = shown[storyIndex];
                    final locked = storyLocked(billing, story);
                    return _BookCard(
                      story: story,
                      code: code,
                      read: readIds.contains(story.id),
                      favorite: favoriteIds.contains(story.id),
                      locked: locked,
                      offline: offline.ready.contains(story.id),
                      // Locked or not, the tap opens the reader route; the
                      // reader itself refuses a locked story and offers the
                      // parent-gated rewarded / paywall choices there.
                      onTap: () => context.push(
                        '/reader',
                        extra: ReaderArgs(story: story),
                      ),
                    );
                  }, childCount: billing.pro ? shown.length : shown.length + shown.length ~/ 7),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One line about reading with no connection, and one button to prepare the
/// device. It sits above the shelf rather than in settings: a parent packing
/// for a flight looks at their library, not at a settings screen.
class _OfflineRow extends StatelessWidget {
  const _OfflineRow({required this.state, required this.onDownload});

  final OfflinePackState state;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (state.scanning || state.withClips == 0) {
      return const SizedBox.shrink();
    }
    if (state.complete) {
      return Row(
        children: [
          Icon(Icons.download_done, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('offlineReady'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('offlineTitle'),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(context.tr('offlineBody'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          if (state.downloading) ...[
            Text(
              context.tr('offlineDownloading', {
                'n': Strings.of(context).d('${state.done}'),
                'm': Strings.of(context).d('${state.total}'),
              }),
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: state.total == 0 ? null : state.done / state.total,
            ),
          ] else
            Align(
              alignment: AlignmentDirectional.centerStart,
              // A quiet button, not the app's full-width primary: preparing
              // the device is a thing a parent does once, and the shelf's job
              // is the stories below it.
              child: TextButton.icon(
                key: const Key('offline-download'),
                onPressed: onDownload,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.download, size: 18),
                label: Text(context.tr('offlineDownload')),
              ),
            ),
          if (state.failed.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.tr('offlineFailed'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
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
    required this.offline,
    required this.onTap,
  });

  final Story story;
  final String code;
  final bool read;
  final bool favorite;
  final bool locked;

  /// This story will play with the radio off: bundled, or downloaded already.
  final bool offline;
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
                // Two states can stop a parent opening a story and they mean
                // different things: the lock is the paywall, this is "already
                // on the device". The lock is a dark badge; this is a bare
                // check on the picture, so they never read as the same kind of
                // thing.
                if (offline && !locked)
                  PositionedDirectional(
                    bottom: 8,
                    start: 8,
                    child: Semantics(
                      label: context.tr('offlineReadyMark'),
                      child: Icon(
                        Icons.download_done,
                        size: 17,
                        color: Colors.white,
                        shadows: const [
                          Shadow(color: Colors.black54, blurRadius: 6),
                        ],
                      ),
                    ),
                  ),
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
                      label: context.tr('lockedTag'),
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
            latinDigits(story.title(code)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          Text(
            context.trn('minutesShort', story.lengthMinutes),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// The string key for an age band: 3-5 becomes age35. Built here so the
/// translation scanner sees no interpolated key at a call site.
String _ageKey(String band) => 'age${band.replaceAll('-', '')}';

/// The string key for a theme: going-to-sleep becomes theme_going-to-sleep.
String _themeKey(String theme) => 'theme_$theme';

/// The distinct values of one story field, in the order the shelf should show
/// them rather than the order they happen to appear in the bank.
List<String> _ages(List<Story> stories) {
  const order = ['3-5', '5-7', '7-9'];
  final present = stories.map((s) => s.ageBand).toSet();
  return order.where(present.contains).toList();
}

List<String> _themes(List<Story> stories) {
  const order = [
    'animals',
    'family',
    'kindness',
    'courage',
    'honesty',
    'sharing',
    'patience',
    'going-to-sleep',
    'nature',
    'heritage',
  ];
  final present = stories.map((s) => s.theme).toSet();
  return order.where(present.contains).toList();
}

/// One line of filter chips that scrolls sideways, with the first chip being
/// "all". A chip that would match nothing is not offered.
class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.label,
    required this.values,
    required this.all,
    required this.selected,
    required this.labelFor,
    required this.onPick,
  });

  final String label;
  final List<String> values;
  final String all;
  final String? selected;
  final String Function(String) labelFor;
  final void Function(String?) onPick;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      ChoiceChip(
        label: Text(all),
        selected: selected == null,
        onSelected: (_) => onPick(null),
      ),
      for (final v in values)
        ChoiceChip(
          label: Text(labelFor(v)),
          selected: selected == v,
          onSelected: (_) => onPick(v),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(letterSpacing: 0.4),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final chip in chips)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: chip,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
