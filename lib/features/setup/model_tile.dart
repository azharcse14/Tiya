import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_core/voice_core.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';

String formatBytes(int bytes, String locale) {
  final gb = bytes >= 1000000000;
  final number = NumberFormat(gb ? '0.0' : '0', locale);
  return gb
      ? '${number.format(bytes / 1e9)} GB'
      : '${number.format(bytes / 1e6)} MB';
}

/// One model with its state and the action that fits it.
class ModelTile extends ConsumerWidget {
  const ModelTile(this.model, {super.key});
  final ModelSpec model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final manager = ref.read(modelManagerProvider);
    final state =
        ref.watch(modelStateProvider(model.id)).value ?? const NotInstalled();
    final details =
        '${formatBytes(model.sizeBytes, l10n.localeName)} · '
        '${l10n.needsRam(NumberFormat('0', l10n.localeName).format(model.minRamGB))}';

    return ListTile(
      title: Text(model.title),
      subtitle: switch (state) {
        NotInstalled() => Text(details),
        Downloading(:final received, :final total) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.downloading(
                NumberFormat.percentPattern(l10n.localeName)
                    .format(total == 0 ? 0 : received / total),
              ),
            ),
            const SizedBox(height: 4),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: total == 0 ? null : received / total,
              ),
            ),
          ],
        ),
        Verifying() => Text(l10n.verifying),
        Installed() => Text(l10n.installed),
        Failed(:final reason) => Text(l10n.downloadFailed(reason)),
      },
      trailing: switch (state) {
        NotInstalled() || Failed() => FilledButton.tonal(
          onPressed: () => _confirm(context, ref),
          child: Text(l10n.download),
        ),
        Downloading() || Verifying() => TextButton(
          onPressed: () => manager.cancel(model.id),
          child: Text(l10n.cancel),
        ),
        Installed() => IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: '${l10n.delete}: ${model.title}',
          onPressed: () => manager.delete(model.id),
        ),
      },
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final device = await ref.read(deviceInfoProvider.future);
    if (!context.mounted) return;
    var wifiOnly = true;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          scrollable: true,
          title: Text(l10n.downloadTitle(model.title)),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.modelSize(formatBytes(model.sizeBytes, l10n.localeName)),
              ),
              Text(
                l10n.deviceFree(
                  NumberFormat('0', l10n.localeName).format(device.freeGB),
                ),
              ),
              Text(l10n.modelLicense(model.license)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.wifiOnly),
                value: wifiOnly,
                onChanged: (value) => setState(() => wifiOnly = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.download),
            ),
          ],
        ),
      ),
    );
    if (agreed ?? false) {
      await ref
          .read(modelManagerProvider)
          .download(model.id, wifiOnly: wifiOnly);
    }
  }
}
