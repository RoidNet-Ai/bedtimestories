import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/narration_player.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/story.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(storiesProvider.notifier).markRead(widget.args.story.id);
      ref.read(narrationProvider.notifier).load(widget.args.story.id);
    });
  }

  @override
  void dispose() {
    ref.read(narrationProvider.notifier).stop();
    super.dispose();
  }

  void _next() {
    final pages = widget.args.story.pages.length;
    if (_index + 1 < pages) {
      setState(() => _index++);
    } else {
      setState(() => _ended = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final story = widget.args.story;
    final scale = ref.watch(storiesProvider).textScale;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(story.title(code)),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: _ended
              ? _End(story: story, code: code)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr('pageOf', {
                        'i': '${_index + 1}',
                        'n': '${story.pages.length}',
                      }),
                      style: theme.textTheme.labelLarge,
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
                        child: SingleChildScrollView(
                          child: Text(
                            story.pages[_index],
                            style: AppTheme.pageText(theme.brightness)
                                .copyWith(
                                    fontSize: 30 * scale,
                                    height: 1.85),
                            textAlign: TextAlign.start,
                          ),
                        ),
                      ),
                    ),
                    const _NarrationBar(),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _next,
                      child: Text(context.tr('next')),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Play, pause and scrub for the story's narration. Hidden entirely when the
/// story has no audio file yet, so the reader never shows a dead control.
class _NarrationBar extends ConsumerWidget {
  const _NarrationBar();

  static String _clock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final narration = ref.watch(narrationProvider);
    if (!narration.available) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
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
        Text(_clock(narration.position),
            style: theme.textTheme.labelMedium),
      ],
    );
  }
}

class _End extends StatelessWidget {
  const _End({required this.story, required this.code});
  final Story story;
  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
        const SizedBox(height: 24),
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
                            child: Text(p,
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
          onPressed: () => context.go('/home'),
          child: Text(context.tr('anotherStory')),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => context.go('/library'),
          child: Text(context.tr('libraryLink')),
        ),
      ],
    );
  }
}
