import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'correction_card.dart';
import 'feedback.dart';

class FeedbackScreen extends ConsumerWidget {
  const FeedbackScreen({required this.sceneId, super.key});
  final String sceneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat('0', l10n.localeName);
    final feedback = ref.watch(feedbackProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.feedbackTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          for (final (label, value) in [
            (l10n.wpm, feedback.wpm),
            (l10n.longPauses, feedback.pauses),
            (l10n.fillers, feedback.fillers),
            (l10n.distinctWords, feedback.distinctWords),
          ])
            MergeSemantics(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                trailing: Text(number.format(value), style: text.headlineSmall),
              ),
            ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(l10n.aiAdvice, style: text.titleMedium),
          ),
          for (final c in feedback.corrections) CorrectionCard(c),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.pushReplacement('/scene/$sceneId'),
            child: Text(l10n.practiseAgain),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.go('/'),
            child: Text(l10n.otherScene),
          ),
        ],
      ),
    );
  }
}
