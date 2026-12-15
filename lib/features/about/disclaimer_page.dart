import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';

/// The short parent note before the first story, and the same page behind
/// Settings > About. One picture, three actionable lines, one button.
class DisclaimerPage extends ConsumerWidget {
  const DisclaimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accepted = ref.watch(storiesProvider).disclaimerAccepted;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(
            accepted ? 'settingsAbout' : 'disclaimerTitle')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.asset('assets/art/moon.webp', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('disclaimerBody'),
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(height: 1.8, fontSize: 19),
          ),
          const SizedBox(height: 24),
          if (!accepted)
            FilledButton(
              onPressed: () async {
                final router = GoRouter.of(context);
                final offer = !ref.read(billingProvider).pro &&
                    !ref.read(storiesProvider).paywallShown;
                await ref.read(storiesProvider.notifier).acceptDisclaimer();
                router.go('/home');
                // Once, after onboarding (never during it, never to a
                // subscriber), with a way past it.
                if (offer) {
                  await ref.read(storiesProvider.notifier).markPaywallShown();
                  await router.push('/paywall',
                      extra: const PaywallArgs(source: 'onboarding'));
                }
              },
              child: Text(context.tr('disclaimerAccept')),
            ),
        ],
      ),
    );
  }
}
