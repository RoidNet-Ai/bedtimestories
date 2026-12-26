import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/parental_gate.dart';

/// Settings a parent can act on, and nothing else: appearance, text size,
/// restore, privacy/terms, WhatsApp (button only, the number is never shown
/// as text), rate/share, a short about, reset. No declarative copy.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _gatedUrl(BuildContext context, String url) async {
    if (!await parentalGate(context)) return;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // No handler available; ignore.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(storiesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AspectRatio(
              aspectRatio: 16 / 6,
              child: Image.asset('assets/art/hero.webp', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: Text(context.tr('settingsTheme')),
                  subtitle: SegmentedButton<String>(
                    // No tick on any of the three rows: at 360dp the tick
                    // took the room "النظام" needs and wrapped it, and the
                    // three rows read as one card only if they match. The
                    // fill still marks the selected segment.
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                          value: 'system',
                          label: Text(context.tr('themeSystem'))),
                      ButtonSegment(
                          value: 'light',
                          label: Text(context.tr('themeLight'))),
                      ButtonSegment(
                          value: 'dark',
                          label: Text(context.tr('themeDark'))),
                    ],
                    selected: {progress.themeCode},
                    onSelectionChanged: (s) =>
                        ref.read(storiesProvider.notifier).setTheme(s.first),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.translate),
                  title: Text(context.tr('settingsLanguage')),
                  subtitle: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                          value: 'ar', label: Text(context.tr('langArabic'))),
                      ButtonSegment(
                          value: 'en', label: Text(context.tr('langEnglish'))),
                      ButtonSegment(
                          value: 'system',
                          label: Text(context.tr('langSystem'))),
                    ],
                    // Three labels in one row: the tick would take the room
                    // "English" needs and wrap it onto a second line.
                    showSelectedIcon: false,
                    selected: {progress.localeCode},
                    onSelectionChanged: (s) => ref
                        .read(storiesProvider.notifier)
                        .setLocaleCode(s.first),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.format_size),
                  title: Text(context.tr('settingsText')),
                  subtitle: SegmentedButton<double>(
                    // Same reason as the language row: the tick squeezed
                    // "Normal" onto two lines.
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                          value: 1.0, label: Text(context.tr('textNormal'))),
                      ButtonSegment(
                          value: 1.2, label: Text(context.tr('textLarge'))),
                      ButtonSegment(
                          value: 1.4, label: Text(context.tr('textLarger'))),
                    ],
                    selected: {progress.textScale},
                    onSelectionChanged: (s) =>
                        ref.read(storiesProvider.notifier).setTextScale(s.first),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.restore_outlined),
                  title: Text(context.tr('paywallRestore')),
                  onTap: () async {
                    if (!await parentalGate(context,
                        bodyKey: 'gateBodyPurchase', multiply: true)) {
                      return;
                    }
                    await ref.read(billingProvider.notifier).restore();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.chat_outlined),
                  title: Text(context.tr('contactWhatsapp')),
                  onTap: () => _gatedUrl(
                      context,
                      AppConfig.getWhatsappUrl(
                          Localizations.localeOf(context).languageCode)),
                ),
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: Text(context.tr('rate')),
                  onTap: () async {
                    if (!await parentalGate(context)) return;
                    try {
                      final r = InAppReview.instance;
                      if (await r.isAvailable()) {
                        await r.requestReview();
                      } else {
                        await r.openStoreListing(
                            appStoreId: '', microsoftStoreId: '');
                      }
                    } catch (_) {
                      // Store not available yet.
                    }
                  },
                ),
                Builder(
                  builder: (tileContext) => ListTile(
                    leading: const Icon(Icons.ios_share),
                    title: Text(context.tr('share')),
                    onTap: () async {
                      final box =
                          tileContext.findRenderObject() as RenderBox?;
                      final origin = box != null
                          ? box.localToGlobal(Offset.zero) & box.size
                          : null;
                      if (!await parentalGate(tileContext)) return;
                      SharePlus.instance.share(ShareParams(
                        text: AppConfig.playStoreUrl,
                        sharePositionOrigin: origin,
                      ));
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(context.tr('settingsPrivacy')),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(ctx.tr('settingsPrivacy')),
                      content: Text(ctx.tr('settingsPrivacyBody')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(ctx.tr('ok'))),
                        TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _gatedUrl(context, AppConfig.privacyPolicyUrl);
                            },
                            child: Text(ctx.tr('settingsPrivacy'))),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of Use (EULA)'),
                  onTap: () => _gatedUrl(context, AppConfig.termsOfUseUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.nightlight_outlined),
                  title: Text(context.tr('settingsAbout')),
                  onTap: () => context.push('/disclaimer'),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: Text(context.tr('settingsReset')),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      content: Text(ctx.tr('settingsResetConfirm')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(ctx.tr('cancel'))),
                        FilledButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await ref
                                .read(storiesProvider.notifier)
                                .resetAll();
                            if (context.mounted) context.go('/onboarding');
                          },
                          child: Text(ctx.tr('settingsResetYes')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
