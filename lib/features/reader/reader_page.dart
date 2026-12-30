import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/ads.dart';
import '../../core/ads/rewarded.dart';
import '../../core/audio/narration_player.dart';
import '../../core/billing/billing.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/story.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/parental_gate.dart';
import '../paywall/paywall_page.dart';

class ReaderArgs {
  const ReaderArgs({required this.story});
  final Story story;
}

/// The whole reading screen: one page of large text, a Next button, and at the
/// end the read-together prompts.
class ReaderPage extends ConsumerStatefulWidget {
  const ReaderPage({super.key, required this.args});
  final ReaderArgs args;

  @override
  ConsumerState<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends ConsumerState<ReaderPage> {
  int _index = 0;
  bool _ended = false;
  late final NarrationController _narration;

  /// Held for the same reason as [_narration]: leaving the page must be able to
  /// write down where the reading stopped, and the page is already gone by then.
  late final StoriesNotifier _stories;
  ProviderSubscription<NarrationState>? _clock;
  Duration _last = Duration.zero;
  Duration _total = Duration.zero;

  /// Whether the reader has already put the player at the saved place. It
  /// happens once per visit, the moment the clip is ready, so a parent who
  /// seeks away afterwards is not dragged back.
  bool _parked = false;

  /// Reading (and its audio) starts only once the story is unlocked. A locked
  /// story reached by any route — list, favorites, filter, restored route —
  /// shows the locked screen and loads nothing.
  bool _started = false;

  void _startIfUnlocked() {
    if (_started || !mounted) return;
    if (storyLocked(ref.read(billingProvider), widget.args.story)) return;
    _started = true;
    _stories.markRead(widget.args.story.id);
    _parkAtSavedPlace(ref.read(narrationProvider));
    _narration.load(widget.args.story.id,
        partSeconds: widget.args.story.audioPartSeconds);
  }

  @override
  void initState() {
    super.initState();
    // Held so the reader can stop the narration after it is unmounted: reading
    // a provider from dispose() is unsafe.
    _narration = ref.read(narrationProvider.notifier);
    _stories = ref.read(storiesProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startIfUnlocked());
    // Every second of the reading passes through here, so the saved place is
    // always the one the parent last heard, not the one a screen was showing.
    _clock = ref.listenManual<NarrationState>(narrationProvider, (prev, next) {
      _last = next.position;
      _total = next.duration;
      if (_heardToTheEnd(next)) {
        _stories.clearPosition(widget.args.story.id);
        return;
      }
      if (prev?.playing == true && !next.playing) {
        _stories.savePosition(widget.args.story.id, next.position);
      }
      _parkAtSavedPlace(next);
    });
  }

  /// A story read over two nights opens where it stopped. The player is put at
  /// the saved place before a finger touches it, so the clock on screen reads
  /// the place and the length together instead of two numbers a parent has to
  /// reconcile.
  void _parkAtSavedPlace(NarrationState n) {
    if (_parked || !n.available || n.duration <= Duration.zero) return;
    _parked = true;
    final saved = _stories.savedPosition(widget.args.story.id);
    if (saved == null || saved >= n.duration - StoriesNotifier.keepFrom) return;
    unawaited(_narration.seek(saved));
  }

  bool _heardToTheEnd(NarrationState n) =>
      n.duration > Duration.zero &&
      n.position >= n.duration - StoriesNotifier.keepFrom;

  @override
  void dispose() {
    _clock?.close();
    // Near the end there is nothing to return to; savePosition itself drops
    // anything under ten seconds, which is a corrected tap rather than a place.
    if (_total == Duration.zero || _last < _total - StoriesNotifier.keepFrom) {
      unawaited(_stories.savePosition(widget.args.story.id, _last));
    }
    _narration.stop();
    super.dispose();
  }

  void _previous() {
    if (_ended) {
      setState(() => _ended = false);
      return;
    }
    if (_index > 0) setState(() => _index--);
  }

  void _next() {
    final pages = widget.args.story.pagesIn(
        Localizations.localeOf(context).languageCode).length;
    if (_index + 1 < pages) {
      setState(() => _index++);
    } else {
      setState(() => _ended = true);
      unawaited(_maybeAskReview());
    }
  }

  /// A finished story is the value moment: ask for a rating there, once,
  /// after the parent has finished at least two stories. Never at launch,
  /// never with an incentive; the settings button stays as the manual path.
  Future<void> _maybeAskReview() async {
    final progress = ref.read(storiesProvider);
    if (progress.reviewPromptShown || progress.readIds.length < 2) return;
    await _stories.markReviewPromptShown();
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable().timeout(const Duration(seconds: 3))) {
        await review.requestReview().timeout(const Duration(seconds: 3));
      }
    } catch (_) {
      // The store decides whether the prompt appears; nothing to recover.
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final story = widget.args.story;
    final billing = ref.watch(billingProvider);
    if (storyLocked(billing, story)) {
      return _LockedStory(story: story, code: code);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _startIfUnlocked());
    final scale = ref.watch(storiesProvider).textScale;
    final favorite =
        ref.watch(storiesProvider).favoriteIds.contains(story.id);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(latinDigits(story.title(code))),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/home'),
        ),
        actions: [
          // The story a child asks for every night should not need hunting
          // for in the shelf tomorrow.
          IconButton(
            tooltip:
                context.tr(favorite ? 'favoriteRemove' : 'favoriteAdd'),
            icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
            onPressed: () => ref
                .read(storiesProvider.notifier)
                .toggleFavorite(story.id),
          ),
        ],
      ),
      body: SafeArea(
        child: GestureDetector(
          // Swipe to turn the page, the way a picture book works: no reaching
          // for the button, and a swipe the other way goes back a page.
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -150) {
              _next();
            } else if (v > 150) {
              _previous();
            }
          },
          child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: _ended
              ? _End(story: story, code: code)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (_index + 1) /
                                  story
                                      .pagesIn(
                                          Localizations.localeOf(context)
                                              .languageCode)
                                      .length,
                              minHeight: 4,
                              backgroundColor: theme.colorScheme.surface
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          context.tr('pageOf', {
                            'i': '${_index + 1}',
                            'n':
                                '${story.pagesIn(Localizations.localeOf(context).languageCode).length}',
                          }),
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (story.sceneFor(_index) != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          story.sceneFor(_index)!,
                          width: double.infinity,
                          height: 230,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    Expanded(
                      child: GestureDetector(
                        onTap: _next,
                        behavior: HitTestBehavior.opaque,
                        // A short fade with a small slide, so a page turns
                        // rather than jumps. Nothing bouncy at bedtime.
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (child, animation) => FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.04, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          ),
                          child: _PageText(
                            key: ValueKey(_index),
                            text: latinDigits(story
                                .pagesIn(
                                    Localizations.localeOf(context).languageCode)[_index]),
                            scale: scale,
                            brightness: theme.brightness,
                          ),
                        ),
                      ),
                    ),
                    _NarrationBar(story: widget.args.story),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _next,
                      child: Text(context.tr('next')),
                    ),
                  ],
                ),
        ),
        ),
      ),
    );
  }
}

/// One page of story text.
///
/// A page is sized to the space above the player: the type steps down from 26
/// to 24 to 22 before it is allowed to scroll, so an ordinary page reads whole
/// on one screen. When even the smallest step does not fit, the text scrolls
/// inside a box trimmed to whole lines, so no line is ever sliced in half at
/// the boundary with the controls, and the bottom fades to say there is more.
class _PageText extends StatelessWidget {
  const _PageText({
    super.key,
    required this.text,
    required this.scale,
    required this.brightness,
  });

  final String text;
  final double scale;
  final Brightness brightness;

  /// Room under the last line, so it never touches the player.
  static const double bottomRoom = 20;

  /// Largest first. A page that fits at 26 stays at 26.
  static const List<double> steps = [26, 24, 22];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final dir = Directionality.of(context);
        TextStyle styleFor(double size) => AppTheme.pageText(brightness)
            .copyWith(fontSize: size * scale, height: 1.8);

        double heightOf(TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: dir,
            textScaler: scaler,
          )..layout(maxWidth: constraints.maxWidth);
          return painter.height;
        }

        for (final size in steps) {
          final style = styleFor(size);
          final height = heightOf(style);
          if (height + bottomRoom <= constraints.maxHeight) {
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: bottomRoom),
              child: Text(text, style: style, textAlign: TextAlign.start),
            );
          }
        }

        final style = styleFor(steps.last);
        final lineHeight = heightOf(style) <= 0
            ? style.fontSize! * style.height!
            : _lineHeight(text, style, dir, scaler, constraints.maxWidth);
        final usable =
            (constraints.maxHeight / lineHeight).floor() * lineHeight;
        final height = usable < lineHeight ? constraints.maxHeight : usable;
        return SizedBox(
          height: height,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.88, 1],
            ).createShader(rect),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: bottomRoom),
              child: Text(text, style: style, textAlign: TextAlign.start),
            ),
          ),
        );
      },
    );
  }

  static double _lineHeight(
    String text,
    TextStyle style,
    TextDirection dir,
    TextScaler scaler,
    double maxWidth,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: dir,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth);
    final metrics = painter.computeLineMetrics();
    if (metrics.isEmpty) return style.fontSize! * style.height!;
    return metrics.first.height;
  }
}

/// Play, pause and scrub for the story's narration. While a clip is being
/// fetched for the first time the control stays disabled and says so; a story
/// with no narration at all shows nothing, so the reader never has a dead
/// player in it.
class _NarrationBar extends ConsumerWidget {
  const _NarrationBar({required this.story});

  final Story story;

  /// Minutes are left unpadded: a four-minute story reads "4:24".
  /// Before the clip has moved, the label is the length alone.
  static bool _atRest(NarrationState n) =>
      n.position.inSeconds == 0 && !n.playing;

  /// After that it is "elapsed / total", so nobody has to guess which number
  /// the bar is showing.
  static String _label(BuildContext context, NarrationState n) => _atRest(n)
      ? _clock(context, n.duration)
      : '${_clock(context, n.position)} / ${_clock(context, n.duration)}';

  static String _clock(BuildContext context, Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return Strings.of(context).d('$m:$s');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final narration = ref.watch(narrationProvider);
    final theme = Theme.of(context);
    if (narration.loading) {
      return Row(
        children: [
          IconButton.filledTonal(
            // Disabled while the clip is fetched, but still announced, so a
            // screen reader says why there is nothing to press yet.
            tooltip: context.tr('audioLoading'),
            onPressed: null,
            icon: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.tr('audioLoading'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (narration.downloadProgress > 0)
            Text(
                Strings.of(context)
                    .d('${(narration.downloadProgress * 100).round()}%'),
                style: theme.textTheme.labelMedium),
        ],
      );
    }
    // A story with a clip that will not play is a failure a parent must be told
    // about: the bar used to vanish here, so the tap simply did nothing. A
    // story with no clip at all is not a failure, and says so quietly instead
    // of pretending there should be a player.
    if (!narration.available) {
      final hasClip = story.audioSeconds != null;
      return Row(
        children: [
          const Icon(Icons.volume_off, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.tr(hasClip ? 'audioUnavailable' : 'audioNone'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (hasClip)
            IconButton(
              tooltip: context.tr('retry'),
              onPressed: () => ref
                  .read(narrationProvider.notifier)
                  .load(story.id, partSeconds: story.audioPartSeconds),
              icon: const Icon(Icons.refresh, size: 20),
            ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_hasStartOverPoint(ref, story, narration))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              // The player is already at last night's place. This is the way
              // back to the beginning for a parent starting the story again,
              // and it sits above the player only at rest, never during a
              // reading that is already moving.
              onPressed: () async {
                final narration = ref.read(narrationProvider.notifier);
                await narration.seek(Duration.zero);
                await ref
                    .read(storiesProvider.notifier)
                    .clearPosition(story.id);
              },
              icon: const Icon(Icons.replay, size: 18),
              label: Text(context.tr('fromStart')),
            ),
          ),
        Row(
          children: [
            IconButton.filledTonal(
              // Named, so a screen reader says what it does and a walk script can
              // find it without guessing at pixels.
              tooltip: context.tr(
                  narration.playing ? 'pauseNarration' : 'playNarration'),
              onPressed: () => ref.read(narrationProvider.notifier).toggle(),
              icon: Icon(narration.playing ? Icons.pause : Icons.play_arrow),
            ),
            Expanded(
              child: Slider(
                value: narration.progress,
                onChanged: (v) => ref.read(narrationProvider.notifier).seek(
                      Duration(
                          milliseconds:
                              (v * narration.duration.inMilliseconds).round()),
                    ),
              ),
            ),
            // Before the
            // narration starts the label shows the story's length instead, which
            // has real digits in it and answers the question a parent has then.
            // Once it has started the label is a pair, elapsed / total, so a
            // glance can never mistake one number for the other.
            Text(
                _label(context, narration),
                semanticsLabel: _atRest(narration)
                    ? context.tr('audioLength')
                    : null,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: theme.colorScheme.onSurfaceVariant,
                )),
          ],
        ),
      ],
    );
  }

  /// Whether there is a place to go back from: a saved place, the player
  /// parked at it, and nothing moving. A story heard to the end has none.
  static bool _hasStartOverPoint(
      WidgetRef ref, Story story, NarrationState narration) {
    final seconds = ref.watch(storiesProvider).positions[story.id];
    if (seconds == null || seconds <= 0) return false;
    if (narration.playing || narration.position <= Duration.zero) return false;
    if (narration.duration <= Duration.zero) return false;
    return Duration(seconds: seconds) <
        narration.duration - StoriesNotifier.keepFrom;
  }
}

class _End extends ConsumerWidget {
  const _End({required this.story, required this.code});
  final Story story;
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Natural break: the story is finished. Leaving the end screen may show
    // one capped interstitial, never during reading, never for Pro.
    Future<void> leave(String route) async {
      await ref
          .read(adsProvider.notifier)
          .maybeShowInterstitial(pro: ref.read(billingProvider).pro);
      if (context.mounted) context.go(route);
    }

    return ListView(
      children: [
        const SizedBox(height: 12),
        Icon(Icons.nightlight_round,
            size: 40, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(context.tr('endTitle'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 18),
        if (story.moral(code).trim().isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('moralTitle'),
                      style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(latinDigits(story.moral(code)),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(height: 1.6, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('promptsTitle'),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                for (final p in story.prompts(code))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  '),
                        Expanded(
                            child: Text(latinDigits(p),
                                style: theme.textTheme.bodyLarge
                                    ?.copyWith(height: 1.6))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => leave('/home'),
          child: Text(context.tr('anotherStory')),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => leave('/library'),
          child: Text(context.tr('libraryLink')),
        ),
      ],
    );
  }
}

/// A paid story a non-subscriber reached: no pages, no audio, no prompts.
/// The parent may unlock this one story with a rewarded ad, or open the
/// paywall (behind the parental gate).
class _LockedStory extends ConsumerWidget {
  const _LockedStory({required this.story, required this.code});
  final Story story;
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(latinDigits(story.title(code))),
        leading: IconButton(
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (story.cover != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(story.cover!, fit: BoxFit.cover),
                        const ColoredBox(color: Color(0x66000000)),
                        const Center(
                          child: Icon(Icons.lock_outline,
                              size: 48, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                )
              else
                const Icon(Icons.lock_outline, size: 56),
              const SizedBox(height: 16),
              Text(context.tr('lockedTag'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(context.tr('lockedBody'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
              const Spacer(),
              OutlinedButton.icon(
                icon: const Icon(Icons.ondemand_video_outlined),
                onPressed: () => showRewardedUnlock(context, ref, story.id),
                label: Text(context.tr('rewardedCta')),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  if (!await parentalGate(context,
                      bodyKey: 'gateBodyPurchase', multiply: true)) {
                    return;
                  }
                  if (!context.mounted) return;
                  context.push('/paywall',
                      extra: const PaywallArgs(source: 'reader'));
                },
                child: Text(context.tr('paywallTitle')),
              ),
              TextButton(
                onPressed: () => context.go('/home'),
                child: Text(context.tr('paywallNotNow')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
