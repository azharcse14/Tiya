import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'feedback.dart';

class CorrectionCard extends ConsumerWidget {
  const CorrectionCard(this.correction, {super.key});
  final Correction correction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final saved = ref.watch(phrasebookProvider).contains(correction);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.youSaid, style: text.labelMedium),
                  Text(correction.original),
                  const SizedBox(height: 8),
                  Text(l10n.better, style: text.labelMedium),
                  Text(correction.corrected, style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text(correction.reason, style: text.bodySmall),
                ],
              ),
            ),
            IconButton(
              icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
              tooltip: saved ? l10n.removePhrase : l10n.savePhrase,
              onPressed: () =>
                  ref.read(phrasebookProvider.notifier).toggle(correction),
            ),
          ],
        ),
      ),
    );
  }
}
