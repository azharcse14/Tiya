import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'correction_card.dart';
import 'feedback.dart';

class FeedbackScreen extends ConsumerWidget {
  const FeedbackScreen({required this.sessionId, super.key});
  final int sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat('0', l10n.localeName);
    final feedback = ref.watch(feedbackProvider(sessionId)).value;
    if (feedback == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.feedbackTitle)),
        body: Center(
          child: ref.watch(feedbackProvider(sessionId)).hasError
              ? Text(l10n.loadFailed)
              : const CircularProgressIndicator(),
        ),
      );
    }
    final session = feedback.session;
    final corrections =
        ref.watch(correctionsProvider(sessionId)).value ?? const [];
    final review = ref.watch(reviewerProvider(sessionId));
    final reviewer = ref.read(reviewerProvider(sessionId).notifier);
    String count(int? value) => value == null ? '–' : number.format(value);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.feedbackTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          for (final (label, value) in [
            (l10n.wpm, count(session.wpm)),
            (l10n.longPauses, count(session.pauses)),
            (l10n.fillers, count(session.fillers)),
            (l10n.distinctWords, count(session.distinctWords)),
            (
              l10n.phrasesUsed,
              '${count(feedback.phrasesUsed)}/${count(feedback.phrases)}',
            ),
          ])
            MergeSemantics(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                trailing: Text(value, style: text.headlineSmall),
              ),
            ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(l10n.aiAdvice, style: text.titleMedium),
          ),
          for (final c in corrections) CorrectionCard(c),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: switch (review) {
              ReviewState.running => Text(l10n.reviewing),
              ReviewState.failed => Text(l10n.reviewFailed),
              ReviewState.done when corrections.isEmpty => Text(
                l10n.noCorrections,
              ),
              ReviewState.done => const SizedBox.shrink(),
            },
          ),
          if (review == ReviewState.running)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          if (review == ReviewState.failed)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: reviewer.start,
                child: Text(l10n.retry),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              reviewer.stop(); // The new scene needs the model.
              context.pushReplacement('/scene/${session.sceneId}');
            },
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
