import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:voice_core/voice_core.dart';

import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import 'scene.dart';

const _icons = {
  'job_interview': Icons.work_outline,
  'restaurant': Icons.restaurant,
  'visa_interview': Icons.badge_outlined,
  'doctor_visit': Icons.medical_services_outlined,
  'airport': Icons.flight_takeoff,
  'shopping': Icons.shopping_bag_outlined,
  'client_call': Icons.phone_in_talk_outlined,
  'small_talk': Icons.chat_bubble_outline,
};

class ScenesScreen extends ConsumerWidget {
  const ScenesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final canListen =
        ref.watch(installedProvider(ModelKind.asr)) &&
        ref.watch(installedProvider(ModelKind.vad));
    final canReply = ref.watch(installedProvider(ModelKind.llm));
    void open(Scene scene) => canListen || canReply
        ? context.push('/${canReply ? 'scene' : 'shadowing'}/${scene.id}')
        : context.push('/setup');
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scenesTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights),
            tooltip: l10n.progress,
            onPressed: () => context.push('/progress'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settings,
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ref
          .watch(scenesProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(child: Text(l10n.loadFailed)),
            data: (scenes) => ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: scenes.length + 1,
              itemBuilder: (_, i) => i > 0
                  ? _SceneCard(scenes[i - 1], onTap: open)
                  : canListen && canReply
                  ? const SizedBox.shrink()
                  : _MissingModel(
                      canListen ? l10n.shadowingOffer : l10n.voiceMissing,
                    ),
            ),
          ),
    );
  }
}

class _MissingModel extends StatelessWidget {
  const _MissingModel(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => context.push('/setup'),
              child: Text(AppLocalizations.of(context).getModels),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SceneCard extends StatelessWidget {
  const _SceneCard(this.scene, {required this.onTap});
  final Scene scene;
  final void Function(Scene) onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(_icons[scene.id] ?? Icons.forum_outlined),
        ),
        title: Text(
          scene.title(l10n.localeName),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text('${scene.characterName} · ${l10n.level(scene.level)}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => onTap(scene),
      ),
    );
  }
}
