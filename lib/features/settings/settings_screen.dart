import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_core/voice_core.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../setup/model_tile.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final voices = ref.watch(voicesProvider).value;
    final update = ref.read(settingsProvider.notifier).update;
    final speed =
        '${NumberFormat('0.0', l10n.localeName).format(settings.speed)}×';
    Widget header(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Semantics(
        header: true,
        child: Text(label, style: Theme.of(context).textTheme.titleSmall),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          header(l10n.language),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'bn', label: Text('বাংলা')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {settings.locale.languageCode},
              onSelectionChanged: (v) =>
                  update((s) => s.copyWith(locale: Locale(v.first))),
            ),
          ),
          header(l10n.voice),
          if (voices != null && voices.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.noVoice),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final voice in voices ?? const <String>[])
                  ChoiceChip(
                    label: Text('English ($voice)'),
                    selected: voice == settings.voice,
                    onSelected: (_) => update((s) => s.copyWith(voice: voice)),
                  ),
              ],
            ),
          ),
          ListTile(title: Text(l10n.voiceSpeed), trailing: Text(speed)),
          Slider(
            min: 0.5,
            max: 1.5,
            divisions: 10,
            value: settings.speed,
            semanticFormatterCallback: (_) => '${l10n.voiceSpeed} $speed',
            onChanged: (v) => update((s) => s.copyWith(speed: v)),
          ),
          header(l10n.models),
          for (final model in ref.watch(modelManagerProvider).catalog)
            if (model.kind != ModelKind.vad) ModelTile(model),
          ListTile(
            leading: const Icon(Icons.file_open_outlined),
            title: Text(l10n.importModel),
            subtitle: Text(l10n.importBody),
            onTap: () => _import(context, ref),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: Text(l10n.deleteData),
            textColor: Theme.of(context).colorScheme.error,
            iconColor: Theme.of(context).colorScheme.error,
            onTap: () => _deleteData(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final manager = ref.read(modelManagerProvider);
    // On Android and iOS the picker hands over a private copy.
    final file = await openFile();
    if (file == null) return;
    final size = await file.length();
    final model = manager.catalog.where((m) => m.sizeBytes == size).firstOrNull;
    if (model == null) {
      await File(file.path).delete();
      messenger.showSnackBar(SnackBar(content: Text(l10n.importUnknown)));
      return;
    }
    await manager.importFile(model.id, file.path);
  }

  Future<void> _deleteData(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteData),
        content: Text(l10n.deleteDataBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (!(agreed ?? false) || !context.mounted) return;
    await ref.read(databaseProvider).deleteEverything();
    if (!context.mounted) return;
    ref.read(settingsProvider.notifier).reset();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.dataDeleted)));
  }
}
