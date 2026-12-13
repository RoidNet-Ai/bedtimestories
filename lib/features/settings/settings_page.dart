import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/parental_gate.dart';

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
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: Text(context.tr('settingsTheme')),
                  subtitle: SegmentedButton<String>(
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
                  leading: const Icon(Icons.language),
                  title: Text(context.tr('settingsLanguage')),
                  // A stretched dropdown puts its chevron at the far edge of
                  // the row, away from the value it belongs to. Compact and
                  // beside the label, the way a control should sit.
                  subtitle: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DropdownButton<String>(
                    value: progress.localeCode,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                          value: 'system',
                          child: Text(context.tr('langSystem'))),
                      const DropdownMenuItem(
                          value: 'ar', child: Text('العربية')),
                      const DropdownMenuItem(
                          value: 'en', child: Text('English')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(storiesProvider.notifier).setLocale(v);
                      }
                    },
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.format_size),
                  title: Text(context.tr('settingsText')),
                  subtitle: SegmentedButton<double>(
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
                  leading: const Icon(Icons.auto_stories_outlined),
                  title: Text(
                      context.tr('readCount', {'n': '${progress.readIds.length}'})),
                ),
                ListTile(
                  leading: const Icon(Icons.person_off_outlined),
                  title: Text(context.tr('noAccount')),
                  subtitle: Text(context.tr('noAccountBody')),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(context.tr('noSubBody')),
                  subtitle: Text(context.tr('restoreHint')),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(context.tr('settingsAbout')),
                  onTap: () => context.push('/disclaimer'),
                ),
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
                      ],
                    ),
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
                ListTile(
                  leading: const Icon(Icons.public),
                  title: Text(context.tr('website')),
                  onTap: () => _gatedUrl(context, AppConfig.website),
                ),
                ListTile(
                  leading: const Icon(Icons.chat_outlined),
                  title: Text(context.tr('contactWhatsapp')),
                  onTap: () =>
                      _gatedUrl(context, AppConfig.getWhatsappUrl(
                          Localizations.localeOf(context).languageCode)),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(context.tr('settingsPrivacy')),
                  subtitle: const Text('roidnet.com'),
                  onTap: () => _gatedUrl(context, AppConfig.privacyPolicyUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Terms of Use'),
                  onTap: () => _gatedUrl(context, AppConfig.termsOfUseUrl),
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
          const SizedBox(height: 16),
          Center(
              child: Text(context.tr('developedBy'),
                  style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}
