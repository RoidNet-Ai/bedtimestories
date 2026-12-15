import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/parental_gate.dart';

class PaywallArgs {
  const PaywallArgs({this.source = 'home'});
  final String source;
}

/// The full-bank unlock for parents: six products (weekly / monthly / yearly
/// / yearly_discount / lifetime / lifetime_discount), the discounted lifetime
/// first as the hero offer. Prices are always the store's own.
///
/// Shown once after onboarding (never during it, never to subscribers), and
/// when a parent chooses it from a locked story. Every purchase, restore and
/// external link sits behind the parental gate. An empty offering shows a
/// message and a way out instead of a dead button; paid stories stay locked
/// either way (fail-closed).
class PaywallPage extends ConsumerWidget {
  const PaywallPage({super.key, this.args = const PaywallArgs()});
  final PaywallArgs args;

  Future<void> _buy(BuildContext context, WidgetRef ref, Package package) async {
    if (!await parentalGate(context,
        bodyKey: 'gateBodyPurchase', multiply: true)) {
      return;
    }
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

  Future<void> _openLink(BuildContext context, String url) async {
    if (!await parentalGate(context)) return;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // No handler available; ignore.
    }
  }

  String _labelKey(String kind) => switch (kind) {
        'pro_weekly' => 'planWeekly',
        'pro_monthly' => 'planMonthly',
        'pro_yearly' => 'planYearly',
        'pro_yearly_discount' => 'planYearlyDiscount',
        'pro_lifetime' => 'planLifetime',
        _ => 'planLifetimeDiscount',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final billing = ref.watch(billingProvider);
    final packages = BillingConfig.packages(billing.current, billing.welcome);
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
          else if (billing.loading && packages.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (packages.isEmpty)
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
            for (var i = 0; i < packages.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: i == 0
                    ? FilledButton(
                        onPressed: billing.loading
                            ? null
                            : () => _buy(context, ref, packages[i]),
                        child: Text(
                          '${context.tr('paywallBestOffer')} · '
                          '${context.tr(_labelKey(BillingConfig.kindOf(packages[i].storeProduct.identifier)))} · '
                          '${Strings.of(context).d(packages[i].storeProduct.priceString)}',
                        ),
                      )
                    : OutlinedButton(
                        onPressed: billing.loading
                            ? null
                            : () => _buy(context, ref, packages[i]),
                        child: Text(
                          '${context.tr(_labelKey(BillingConfig.kindOf(packages[i].storeProduct.identifier)))} · '
                          '${Strings.of(context).d(packages[i].storeProduct.priceString)}',
                        ),
                      ),
              ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () async {
              if (!await parentalGate(context,
                  bodyKey: 'gateBodyPurchase', multiply: true)) {
                return;
              }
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => _openLink(context, AppConfig.termsOfUseUrl),
                child: const Text('Terms of Use (EULA)'),
              ),
              TextButton(
                onPressed: () => _openLink(context, AppConfig.privacyPolicyUrl),
                child: Text(context.tr('settingsPrivacy')),
              ),
            ],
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
