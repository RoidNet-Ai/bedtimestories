import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/billing/billing.dart';
import '../../core/config/app_config.dart';
import '../../core/data/stories.dart';
import '../../core/l10n/strings.dart';
import '../../core/models/story.dart';
import '../../core/state/app_state.dart';
import '../paywall/paywall_page.dart';
import '../reader/reader_page.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = Localizations.localeOf(context).languageCode;
    final bank = ref.watch(storyBankProvider);
    final readIds = ref.watch(storiesProvider).readIds;
    final billing = ref.watch(billingProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('libraryTitle'))),
      body: bank.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(context.tr('retry'))),
        data: (all) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
              child: Text(context.tr('librarySub'),
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
            for (var i = 0; i < all.length; i++)
              Builder(builder: (_) {
                final Story story = all[i];
                final locked = billing.gating &&
                    !billing.pro &&
                    i >= AppConfig.freeStories;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      title: Text(story.title(code),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600)),
                      subtitle: Text(context
                          .tr('minutesShort', {'n': '${story.minutes}'})),
                      trailing: locked
                          ? Icon(Icons.lock_outline,
                              color: Theme.of(context).colorScheme.primary)
                          : readIds.contains(story.id)
                              ? Text(context.tr('readTag'),
                                  style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary))
                              : const Icon(Icons.chevron_right),
                      onTap: () {
                        if (locked) {
                          context.push('/paywall',
                              extra: const PaywallArgs(source: 'library'));
                          return;
                        }
                        context.push('/reader', extra: ReaderArgs(story: story));
                      },
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
