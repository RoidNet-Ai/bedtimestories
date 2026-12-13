import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/billing/billing.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/parental_gate.dart';

class PaywallArgs {
  const PaywallArgs({this.source = 'home'});
  final String source;
}

/// The full-bank unlock for parents. It is never shown on open: it appears
/// after the parent has read a few stories, or when they tap a locked one.
///
/// In a child-directed app every purchase action sits behind the parental
/// gate, so a child tapping the button cannot buy anything.
///
/// Safe when the store side is missing: no RevenueCat key means billing is
/// unconfigured and nothing is gated; an empty offering shows a message and a
/// way out instead of a dead button.
class PaywallPage extends ConsumerWidget {
  const PaywallPage({super.key, this.args = const PaywallArgs()});
  final PaywallArgs args;

  Future<void> _buy(BuildContext context, WidgetRef ref, Package package) async {
    if (!await parentalGate(context)) return;
    final ok = await ref.read(billingProvider.notifier).buy(package);
    if (!context.mounted) return;
    if (ok) {
      context.pop();
      return;
    }
    if (ref.read(billingProvider).error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('purchaseFailed'))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final billing = ref.watch(billingProvider);
    final package = BillingConfig.singlePackage(billing.current);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('paywallTitle')),
        leading: IconButton(
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(context.tr('paywallSub'),
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final k in const ['paywallB1', 'paywallB2', 'paywallB3'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_circle_outline,
                              size: 20, color: theme.colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(context.tr(k),
                                  style: theme.textTheme.bodyLarge)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (billing.pro)
            Text(context.tr('paywallThanks'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium)
          else if (billing.loading)
            const Center(child: CircularProgressIndicator())
          else if (package == null)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Icon(Icons.storefront_outlined,
                      size: 24, color: theme.colorScheme.primary),
                  const SizedBox(height: 10),
                  Text(context.tr('paywallUnavailable'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 14),
                  FilledButton.tonal(
                    onPressed: () =>
                        ref.read(billingProvider.notifier).refreshOfferings(),
                    child: Text(context.tr('retry')),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FilledButton(
                onPressed: () => _buy(context, ref, package),
                child: Text(
                  '${context.tr('paywallCta')} · '
                  '${Strings.of(context).d(package.storeProduct.priceString)}',
                ),
              ),
            ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () async {
              if (!await parentalGate(context)) return;
              await ref.read(billingProvider.notifier).restore();
              if (!context.mounted) return;
              if (ref.read(billingProvider).pro) context.pop();
            },
            child: Text(context.tr('paywallRestore')),
          ),
          TextButton(
            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
            child: Text(context.tr('paywallNotNow')),
          ),
          const SizedBox(height: 8),
          Text(context.tr('paywallLegal'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
