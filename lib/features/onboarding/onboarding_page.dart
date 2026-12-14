import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.nightlight_round,
                  size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 24),
              Text(context.tr('welcomeTitle'),
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text(context.tr('welcomeSub'),
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
              const SizedBox(height: 28),
              for (final k in const ['welcomeB1', 'welcomeB2', 'welcomeB3'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(context.tr(k),
                              style: theme.textTheme.bodyLarge)),
                    ],
                  ),
                ),
              const Spacer(),
              // The one line in English, and the same line in Arabic: a reader
              // whose device is in English has just opened an Arabic app, and
              // this is where they find out what they are holding.
              // Left to right, in a right-to-left page: an English sentence laid
              // out right to left puts its full stop at the start of the line,
              // which is how it read in the first capture of this screen.
              Text(contentLanguageNoteInEnglish,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.5)),
              const SizedBox(height: 4),
              Text(context.tr('contentLanguageNote'),
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.5)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  await ref.read(storiesProvider.notifier).setOnboarded();
                  if (!context.mounted) return;
                  final accepted =
                      ref.read(storiesProvider).disclaimerAccepted;
                  context.go(accepted ? '/home' : '/disclaimer');
                },
                child: Text(context.tr('onboardingDone')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
