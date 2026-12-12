import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/data/stories.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';
import '../reader/reader_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, int minutes) async {
    final all = ref.read(storyBankProvider).asData?.value;
    if (all == null) return;
    final billing = ref.read(billingProvider);
    // Without billing keys nothing is gated; with them, tonight's story is
    // picked from the free set so the free path is never blocked.
    final pool = billing.gating
        ? all.take(AppConfig.freeStories).toList()
        : all;
    final readIds = ref.read(storiesProvider).readIds;
    final story = pickStory(pool, readIds, minutes);
    await context.push('/reader', extra: ReaderArgs(story: story));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bank = ref.watch(storyBankProvider);
    final count = bank.asData?.value.length ?? 0;
    final billing = ref.watch(billingProvider);
    final progress = ref.watch(storiesProvider);

    // The unlock is offered after value, never on open: three stories read.
    if (billing.gating && !progress.paywallShown && progress.readIds.length >= 3) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final router = GoRouter.of(context);
        await ref.read(storiesProvider.notifier).markPaywallShown();
        router.push('/paywall', extra: const PaywallArgs(source: 'after_stories'));
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('appName'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(context.tr('homeKicker'),
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary)),
              const SizedBox(height: 6),
              Text(context.tr('homeSub'),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => _open(context, ref, 5),
                child: Text(context.tr('pickFive')),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _open(context, ref, 10),
                child: Text(context.tr('pickTen')),
              ),
              const SizedBox(height: 12),
              Text(context.tr('pickHint'),
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center),
              const Spacer(),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/library'),
                child: Text(count == 0
                    ? context.tr('libraryLink')
                    : '${context.tr('libraryLink')} · ${context.tr('storiesCount', {'n': '$count'})}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
