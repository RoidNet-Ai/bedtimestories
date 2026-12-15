import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/parental_gate.dart';

class PaywallArgs {
  const PaywallArgs({this.source = 'home', this.discount = false});
  final String source;

  /// True for the discount offer shown when the first paywall is closed.
  final bool discount;
}

/// Emulator-only proof build flag. The release-emulator workflow sets it so
/// the price layout and the Latin-digit conversion can be photographed with
/// no Play account on the emulator; the store and Telegram builds never set
/// it, so no sample price can reach a user. A guard test holds that line.
const bool paywallPreviewPrices = bool.fromEnvironment('PAYWALL_PREVIEW');

/// Sample store price strings exactly as a localised store hands them back
/// (Arabic-Indic digits), for the preview build only. They are rendered
/// through the same Latin-digit conversion as real prices.
const List<({String labelKey, String priceString})> _previewRegular = [
  (labelKey: 'planLifetime', priceString: '٢٬١٣٥٫٩٩ TRY'),
  (labelKey: 'planYearly', priceString: '١٬٢٢٩٫٩٩ TRY'),
  (labelKey: 'planMonthly', priceString: '٣٠٤٫٩٩ TRY'),
  (labelKey: 'planWeekly', priceString: '١٨٤٫٩٩ TRY'),
];
const List<({String labelKey, String priceString})> _previewDiscount = [
  (labelKey: 'planLifetimeDiscount', priceString: '١٬٥٢٥٫٩٩ TRY'),
  (labelKey: 'planYearlyDiscount', priceString: '٩١٩٫٩٩ TRY'),
];

/// One plan button: label and the store's own price, always in Latin digits
/// even when the store localises the price into Arabic-Indic digits.
class PaywallPlanButton extends StatelessWidget {
  const PaywallPlanButton({
    super.key,
    required this.label,
    required this.priceString,
    required this.hero,
    required this.onPressed,
  });

  final String label;
  final String priceString;
  final bool hero;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      '$label · ${Strings.of(context).d(priceString)}',
      textAlign: TextAlign.center,
    );
    return hero
        ? FilledButton(onPressed: onPressed, child: text)
        : OutlinedButton(onPressed: onPressed, child: text);
  }
}

/// The full-bank unlock for parents.
///
/// First showing: the four regular products only (weekly / monthly / yearly /
/// lifetime). Closing it (X, "not now", or system back) immediately shows the
/// discount offer with the two real discount products; closing that goes
/// home. The same sequence runs from onboarding and from a locked story, and
/// it cannot loop: the discount screen's close never opens another paywall.
/// Prices are always the store's own, rendered in Latin digits. Every
/// purchase, restore and external link sits behind the parental gate. Paid
/// stories stay locked when offerings are empty (fail-closed).
class PaywallPage extends ConsumerWidget {
  const PaywallPage({super.key, this.args = const PaywallArgs()});
  final PaywallArgs args;

  /// The one close path for X, "not now" and system back.
  void _close(BuildContext context) {
    if (args.discount) {
      context.go('/home');
      return;
    }
    // Replace, so back from the discount offer cannot return here and loop.
    context.pushReplacement(
      '/paywall',
      extra: PaywallArgs(source: args.source, discount: true),
    );
  }

  Future<void> _buy(BuildContext context, WidgetRef ref, Package package) async {
    if (!await parentalGate(context,
        bodyKey: 'gateBodyPurchase', multiply: true)) {
      return;
    }
    final ok = await ref.read(billingProvider.notifier).buy(package);
    if (!context.mounted) return;
    if (ok) {
      context.go('/home');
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
    final packages = BillingConfig.packages(
      billing.current,
      billing.welcome,
      discount: args.discount,
    );
    final preview =
        paywallPreviewPrices && packages.isEmpty && !billing.pro
            ? (args.discount ? _previewDiscount : _previewRegular)
            : const <({String labelKey, String priceString})>[];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context
              .tr(args.discount ? 'discountTitle' : 'paywallTitle')),
          leading: IconButton(
            tooltip: context.tr('close'),
            icon: const Icon(Icons.close),
            onPressed: () => _close(context),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: AspectRatio(
                aspectRatio: 16 / 8,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/art/hero.webp', fit: BoxFit.cover),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.indigoDeep.withValues(alpha: 0.72),
                          ],
                          stops: const [0.45, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      right: 18,
                      bottom: 14,
                      child: Text(
                        context.tr(
                            args.discount ? 'discountSub' : 'paywallSub'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.cream,
                          fontWeight: FontWeight.w800,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!args.discount)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in const ['paywallB1', 'paywallB2', 'paywallB3'])
                    Chip(
                      avatar: Icon(Icons.check_circle_outline,
                          size: 18, color: theme.colorScheme.primary),
                      label: Text(context.tr(k)),
                    ),
                ],
              ),
            if (!args.discount) const SizedBox(height: 16),
            if (billing.pro)
              Text(context.tr('paywallThanks'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium)
            else if (billing.loading && packages.isEmpty && preview.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (packages.isEmpty && preview.isEmpty)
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
                      onPressed: () => ref
                          .read(billingProvider.notifier)
                          .refreshOfferings(),
                      child: Text(context.tr('retry')),
                    ),
                  ],
                ),
              )
            else ...[
              for (var i = 0; i < packages.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaywallPlanButton(
                    label: i == 0
                        ? '${context.tr('paywallBestOffer')} · '
                            '${context.tr(_labelKey(BillingConfig.kindOf(packages[i].storeProduct.identifier)))}'
                        : context.tr(_labelKey(BillingConfig.kindOf(
                            packages[i].storeProduct.identifier))),
                    priceString: packages[i].storeProduct.priceString,
                    hero: i == 0,
                    onPressed: billing.loading
                        ? null
                        : () => _buy(context, ref, packages[i]),
                  ),
                ),
              for (var i = 0; i < preview.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaywallPlanButton(
                    label: i == 0
                        ? '${context.tr('paywallBestOffer')} · '
                            '${context.tr(preview[i].labelKey)}'
                        : context.tr(preview[i].labelKey),
                    priceString: preview[i].priceString,
                    hero: i == 0,
                    // Preview build only: nothing here can be bought.
                    onPressed: () {},
                  ),
                ),
            ],
            const SizedBox(height: 4),
            TextButton(
              onPressed: () async {
                if (!await parentalGate(context,
                    bodyKey: 'gateBodyPurchase', multiply: true)) {
                  return;
                }
                await ref.read(billingProvider.notifier).restore();
                if (!context.mounted) return;
                if (ref.read(billingProvider).pro) context.go('/home');
              },
              child: Text(context.tr('paywallRestore')),
            ),
            TextButton(
              onPressed: () => _close(context),
              child: Text(context.tr('paywallNotNow')),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _openLink(context, AppConfig.termsOfUseUrl),
                  child: const Text('Terms of Use (EULA)'),
                ),
                TextButton(
                  onPressed: () =>
                      _openLink(context, AppConfig.privacyPolicyUrl),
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
      ),
    );
  }
}
