import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/database.dart';
import '../../app/english.dart';
import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../shadowing/word_match.dart';

class CorrectionCard extends ConsumerWidget {
  const CorrectionCard(this.correction, {super.key});
  final Correction correction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final saved = correction.saved;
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
                  Semantics(
                    attributedLabel: englishLabel(correction.original),
                    excludeSemantics: true,
                    child: Text(correction.original),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.better, style: text.labelMedium),
                  Semantics(
                    attributedLabel: englishLabel(correction.corrected),
                    excludeSemantics: true,
                    child: Text.rich(_marked(context), style: text.bodyLarge),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
              tooltip: saved ? l10n.removePhrase : l10n.savePhrase,
              onPressed: () =>
                  ref.read(databaseProvider).setSaved(correction, !saved),
            ),
          ],
        ),
      ),
    );
  }

  /// The better sentence, with the words that were not in the original marked.
  TextSpan _marked(BuildContext context) {
    final kept = matchWords(correction.corrected, correction.original);
    final changed = TextStyle(
      fontWeight: FontWeight.bold,
      color: Theme.of(context).colorScheme.primary,
    );
    return TextSpan(
      children: [
        for (final (i, word) in correction.corrected.split(' ').indexed)
          TextSpan(
            text: i == 0 ? word : ' $word',
            style: kept[i] ? null : changed,
          ),
      ],
    );
  }
}
