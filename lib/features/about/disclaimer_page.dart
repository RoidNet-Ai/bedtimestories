import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';

class DisclaimerPage extends ConsumerWidget {
  const DisclaimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accepted = ref.watch(storiesProvider).disclaimerAccepted;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('disclaimerTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.menu_book_outlined,
              size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(context.tr('disclaimerBody'),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.7)),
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
