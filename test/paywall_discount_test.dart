// Closing the first paywall immediately shows the discount offer; closing
// that goes home. No loop back to the first paywall.
import 'dart:io';

import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:bedtimestories/features/paywall/paywall_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _FakeBilling extends BillingNotifier {
  @override
  BillingState build() => const BillingState(configured: true);
}

void main() {
  Future<void> pumpPaywall(WidgetTester t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final router = GoRouter(
      initialLocation: '/paywall',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: '/paywall',
          builder: (_, state) => PaywallPage(
              args: state.extra as PaywallArgs? ?? const PaywallArgs()),
        ),
      ],
    );
    await t.pumpWidget(ProviderScope(
      overrides: [billingProvider.overrideWith(() => _FakeBilling())],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
  }

  testWidgets('close shows discount, close again goes home', (t) async {
    await pumpPaywall(t);
    expect(find.text(Strings('ar').t('paywallTitle')), findsOneWidget);
    expect(find.text(Strings('ar').t('discountTitle')), findsNothing);

    await t.tap(find.text(Strings('ar').t('paywallNotNow')));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text(Strings('ar').t('discountTitle')), findsOneWidget);
    expect(find.text(Strings('ar').t('discountSub')), findsOneWidget);

    await t.tap(find.text(Strings('ar').t('paywallNotNow')));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('HOME'), findsOneWidget);
    expect(find.byType(PaywallPage), findsNothing);
  });

  testWidgets('the X follows the same sequence', (t) async {
    await pumpPaywall(t);
    await t.tap(find.byIcon(Icons.close));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text(Strings('ar').t('discountTitle')), findsOneWidget);
    await t.tap(find.byIcon(Icons.close));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('HOME'), findsOneWidget);
  });

  test('preview prices can never reach store or Telegram builds', () {
    for (final wf in [
      '.github/workflows/send_apk.yml',
      '.github/workflows/release.yml',
    ]) {
      final src = File(wf).readAsStringSync();
      expect(src.contains('PAYWALL_PREVIEW'), isFalse,
          reason: '$wf must never set the preview flag');
    }
    final emulator =
        File('.github/workflows/release_emulator.yml').readAsStringSync();
    expect(emulator.contains('PAYWALL_PREVIEW=true'), isTrue,
        reason: 'the emulator proof build is the one place preview is on');
  });

  testWidgets('a localised Arabic-Indic price renders in Latin digits',
      (t) async {
    await t.pumpWidget(const MaterialApp(
      locale: Locale('ar'),
      supportedLocales: [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: PaywallPlanButton(
          label: 'مدى الحياة مخفّض',
          priceString: '١٬٥٢٥٫٩٩ TRY',
          hero: true,
          onPressed: null,
        ),
      ),
    ));
    await t.pump();
    expect(find.textContaining('1,525.99 TRY'), findsOneWidget);
    expect(find.textContaining('١'), findsNothing);
  });
}
