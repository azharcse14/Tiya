import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../feedback/correction_card.dart';
import '../feedback/feedback.dart';
import '../feedback/metrics.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat('0', l10n.localeName);
    final sessions = ref.watch(sessionsProvider).value ?? const [];
    final phrases = ref.watch(phrasebookProvider).value ?? const [];
    final wpm = [for (final s in sessions) ?s.wpm];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.progress)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          MergeSemantics(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.local_fire_department_outlined),
              title: Text(l10n.streak),
              trailing: Text(
                number.format(
                  streak(sessions.map((s) => s.startedAt), DateTime.now()),
                ),
                style: text.headlineSmall,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.wpmChart, style: text.titleMedium),
          const SizedBox(height: 12),
          if (wpm.isEmpty)
            Text(l10n.wpmEmpty)
          else
            _WpmChart(wpm.skip(max(0, wpm.length - 10)).toList(), number),
          const SizedBox(height: 32),
          Semantics(
            header: true,
            child: Text(l10n.phrasebook, style: text.titleMedium),
          ),
          if (phrases.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.phrasebookEmpty),
            ),
          for (final c in phrases) CorrectionCard(c),
        ],
      ),
    );
  }
}

class _WpmChart extends StatelessWidget {
  const _WpmChart(this.values, this.number);
  final List<int> values;
  final NumberFormat number;

  @override
  Widget build(BuildContext context) {
    final top = values.fold(1, max);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final value in values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  FittedBox(child: Text(number.format(value))),
                  const SizedBox(height: 4),
                  Container(
                    height: 120 * value / top,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
