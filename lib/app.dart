import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/ads/ad_widgets.dart';
import 'core/ads/ads.dart';
import 'core/billing/billing.dart';
import 'core/l10n/strings.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'features/about/disclaimer_page.dart';
import 'features/home/home_page.dart';
import 'features/library/library_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'features/reader/reader_page.dart';
import 'features/settings/settings_page.dart';

/// One router per app instance, so a fresh start always begins at home.
GoRouter createRouter() => GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/library',
              builder: (_, state) => LibraryPage(
                initialFavoritesOnly:
                    state.uri.queryParameters['favorites'] == '1',
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
          ],
        ),
      ],
    ),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    GoRoute(path: '/disclaimer', builder: (_, _) => const DisclaimerPage()),
    GoRoute(
      path: '/paywall',
      builder: (_, state) =>
          PaywallPage(args: state.extra as PaywallArgs? ?? const PaywallArgs()),
    ),
    GoRoute(
      path: '/reader',
      builder: (_, state) => ReaderPage(args: state.extra as ReaderArgs),
    ),
  ],
);

class BedtimeStoriesApp extends ConsumerStatefulWidget {
  const BedtimeStoriesApp({super.key});

  @override
  ConsumerState<BedtimeStoriesApp> createState() => _BedtimeStoriesAppState();
}

class _BedtimeStoriesAppState extends ConsumerState<BedtimeStoriesApp> {
  late final GoRouter _router = createRouter();

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storiesProvider);
    ref.watch(billingProvider); // starts billing; limits follow it
    final mode = switch (progress.themeCode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    // A chosen language wins; 'system' leaves it to the device, and the
    // resolution below reads English only when the device asks for it.
    final locale = switch (progress.localeCode) {
      'ar' => const Locale('ar'),
      'en' => const Locale('en'),
      _ => null,
    };
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (ctx) => ctx.tr('appName'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: mode,
      // Two locales. The owner's decision on 2026-12-13 was Arabic only,
      // because an English shell around an Arabic story made no sense; the
      // stories now carry their own English pages, titles and morals, so the
      // shell follows the reader instead. The stories stay the app's own:
      // whatever the device asks for, only these two are honoured.
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localeListResolutionCallback: (locales, supported) {
        for (final l in locales ?? const <Locale>[]) {
          if (l.languageCode == 'en') return const Locale('en');
        }
        return const Locale('ar');
      },
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        // The system bars take the app's own surface, so the page does not
        // start inside a grey band that belongs to the system.
        final dark = Theme.of(context).brightness == Brightness.dark;
        final surface = Theme.of(context).scaffoldBackgroundColor;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: surface,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: surface,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: _FirstRunGate(router: _router, child: child!),
        );
      },
    );
  }
}

class _FirstRunGate extends ConsumerWidget {
  const _FirstRunGate({required this.router, required this.child});
  final GoRouter router;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(storiesProvider);
    ref.watch(billingProvider); // starts billing; limits follow it
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final loc = router.routeInformationProvider.value.uri.path;
      if (!progress.onboarded) {
        if (loc != '/onboarding') router.go('/onboarding');
      } else if (!progress.disclaimerAccepted) {
        if (loc != '/disclaimer') router.go('/disclaimer');
      }
    });
    return child;
  }
}

class _Shell extends ConsumerStatefulWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell>
    with WidgetsBindingObserver {
  DateTime? _lastBack;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed &&
        _backgroundedAt != null) {
      final away = DateTime.now().difference(_backgroundedAt!);
      _backgroundedAt = null;
      // App-open only on a real return from background, never first launch.
      if (away >= const Duration(seconds: 3)) {
        ref
            .read(adsProvider.notifier)
            .maybeShowAppOpen(pro: ref.read(billingProvider).pro);
      }
    }
  }
  StatefulNavigationShell get shell => widget.shell;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (shell.currentIndex != 0) {
          shell.goBranch(0);
          return;
        }
        final now = DateTime.now();
        if (_lastBack != null &&
            now.difference(_lastBack!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(context.tr('pressBackAgain')),
          ),
        );
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Banner directly above the bottom bar, never under/behind it.
            const BannerAdWidget(),
            NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.nightlight_outlined),
              selectedIcon: const Icon(Icons.nightlight),
              label: context.tr('tabTonight'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_stories_outlined),
              selectedIcon: const Icon(Icons.auto_stories),
              label: context.tr('tabLibrary'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: context.tr('tabSettings'),
            ),
            ],
            ),
          ],
        ),
      ),
    );
  }
}
