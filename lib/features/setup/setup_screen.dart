import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_core/voice_core.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../conversation/parrot.dart';
import 'model_tile.dart';

class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat('0', l10n.localeName);
    final device = ref.watch(deviceInfoProvider).value;
    final best = ref.watch(recommendedModelProvider).value;
    final catalog = ref.watch(modelManagerProvider).catalog;
    final shown = catalog.where((m) => m.kind != ModelKind.vad);
    final needed = [...shown.where((m) => m.kind == ModelKind.asr), ?best];
    final others = shown.where((m) => !needed.contains(m));
    bool installed(ModelKind kind) => catalog
        .where((m) => m.kind == kind)
        .map((m) => ref.watch(modelStateProvider(m.id)).value)
        .any((state) => state is Installed);
    final ready = ModelKind.values.map(installed).every((done) => done);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                children: [
                  const SizedBox(
                    height: 160,
                    child: Parrot(state: VoiceSessionState.idle),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.setupTitle,
                            style: text.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.setupBody),
                        if (device != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            '${l10n.deviceRam(number.format(device.ramGB))}\n'
                            '${l10n.deviceFree(number.format(device.freeBytes ~/ 1e9))}',
                          ),
                        ],
                      ],
                    ),
                  ),
                  _Header(l10n.recommended),
                  for (final model in needed) ModelTile(model),
                  _Header(l10n.otherModels),
                  for (final model in others) ModelTile(model),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ready
                    ? FilledButton(
                        onPressed: () => context.go('/'),
                        child: Text(l10n.continueLabel),
                      )
                    : OutlinedButton(
                        onPressed: () => context.go('/'),
                        child: Text(l10n.notNow),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Semantics(
      header: true,
      child: Text(label, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}
