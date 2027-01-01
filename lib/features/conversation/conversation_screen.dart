import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_core/voice_core.dart';

import '../../app/database.dart';
import '../../app/english.dart';
import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../feedback/metrics.dart';
import '../scenes/scene.dart';
import 'parrot.dart';

class ConversationScreen extends ConsumerWidget {
  const ConversationScreen({required this.sceneId, super.key});
  final String sceneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scene = ref
        .watch(scenesProvider)
        .value
        ?.where((s) => s.id == sceneId)
        .firstOrNull;
    if (scene == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: ref.watch(scenesProvider).isLoading
              ? const CircularProgressIndicator()
              : Text(AppLocalizations.of(context).loadFailed),
        ),
      );
    }
    return _Conversation(scene);
  }
}

class _Conversation extends ConsumerStatefulWidget {
  const _Conversation(this.scene);
  final Scene scene;

  @override
  ConsumerState<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends ConsumerState<_Conversation> {
  late final VoiceSession _session;
  late final AppLifecycleListener _lifecycle;
  final _input = TextEditingController();
  final _startedAt = DateTime.now();
  bool _typing = false;
  bool _ending = false;

  @override
  void initState() {
    super.initState();
    final reply = ref.read(replyEngineProvider);
    if (ref.read(replyModelProvider) case final model?) {
      reply.load(model).ignore(); // The session reports it.
    }
    _session = VoiceSession(
      speech: ref.read(speechEngineProvider),
      reply: reply,
      output: ref.read(speechOutputProvider),
      system: widget.scene.systemPrompt,
      opening: widget.scene.opening,
      closing: closingLine,
      maxTurns: widget.scene.maxTurns,
    );
    _lifecycle = AppLifecycleListener(onHide: _session.interrupt);
    unawaited(_session.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _session.dispose();
    _input.dispose();
    super.dispose();
  }

  Future<void> _end() async {
    if (_ending) return;
    _ending = true;
    try {
      // Feedback needs the model, so the session must be done with it.
      await _session.interrupt();
      if (!mounted) return;
      if (_session.userTurns == 0) return context.pop();
      final metrics = measure(_session.turns);
      final id = await ref
          .read(databaseProvider)
          .addSession(
            SessionsCompanion.insert(
              sceneId: widget.scene.id,
              startedAt: _startedAt,
              endedAt: DateTime.now(),
              wpm: Value(metrics.wpm),
              pauses: metrics.pauses,
              fillers: metrics.fillers,
              distinctWords: metrics.distinctWords,
            ),
            _session.turns,
          );
      if (mounted) context.pushReplacement('/feedback/$id');
    } finally {
      _ending = false;
    }
  }

  void _send() {
    unawaited(_session.sendText(_input.text));
    _input.clear();
  }

  void _showHints() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.hints, style: Theme.of(context).textTheme.titleLarge),
              for (final phrase in widget.scene.usefulPhrases)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    attributedLabel: englishLabel(phrase),
                    excludeSemantics: true,
                    child: Text(
                      phrase,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Without a voice the captions are the only way to follow.
    final mute = ref.watch(voicesProvider).value?.isEmpty ?? false;
    final captions =
        mute || ref.watch(settingsProvider.select((s) => s.captions));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.scene.title(l10n.localeName)),
        actions: [
          IconButton(
            icon: Icon(
              captions ? Icons.subtitles : Icons.subtitles_off_outlined,
            ),
            tooltip: captions ? l10n.captionsHide : l10n.captionsShow,
            onPressed: mute
                ? null
                : () => ref
                      .read(settingsProvider.notifier)
                      .update((s) => s.copyWith(captions: !captions)),
          ),
          TextButton(onPressed: _end, child: Text(l10n.end)),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _session,
          builder: (context, _) => Column(
            children: [
              Expanded(flex: 2, child: Parrot(state: _session.state)),
              Expanded(
                flex: 3,
                child: captions ? _captions(l10n) : const SizedBox.shrink(),
              ),
              _status(l10n),
              _session.finished && _session.state == VoiceSessionState.idle
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: FilledButton(
                        onPressed: _end,
                        child: Text(l10n.seeFeedback),
                      ),
                    )
                  : _controls(l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _captions(AppLocalizations l10n) {
    final lines = [
      for (final turn in _session.turns)
        (turn.speaker == Speaker.user, turn.text),
      if (_session.partial.isNotEmpty) (true, '${_session.partial}…'),
    ].reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: lines.length,
      itemBuilder: (context, i) {
        final (mine, text) = lines[i];
        final colors = Theme.of(context).colorScheme;
        return Align(
          alignment: mine
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: 0.85,
            child: Semantics(
              attributedLabel: englishLabel(
                text,
                prefix: '${mine ? l10n.you : widget.scene.characterName}: ',
              ),
              excludeSemantics: true,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: mine
                      ? colors.primaryContainer
                      : colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    color: mine ? colors.onPrimaryContainer : colors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _status(AppLocalizations l10n) {
    final label = switch (_session.state) {
      VoiceSessionState.idle when _session.finished => l10n.sceneFinished,
      VoiceSessionState.idle when _session.micDenied => l10n.micDenied,
      VoiceSessionState.idle when _session.heardNothing => l10n.heardNothing,
      VoiceSessionState.idle => l10n.stateIdle,
      VoiceSessionState.listening => l10n.stateListening,
      VoiceSessionState.thinking => l10n.stateThinking,
      VoiceSessionState.speaking when _session.finished => l10n.sceneFinished,
      VoiceSessionState.speaking => l10n.stateSpeaking,
      VoiceSessionState.error when _session.replyUnavailable =>
        l10n.replyUnavailable,
      VoiceSessionState.error => l10n.stateError,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Semantics(
        liveRegion: true,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }

  Widget _controls(AppLocalizations l10n) {
    final listening = _session.state == VoiceSessionState.listening;
    final busy =
        _session.state == VoiceSessionState.thinking || _session.finished;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          if (_typing || _session.micDenied)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _input,
                autofocus: _typing,
                textInputAction: TextInputAction.send,
                onSubmitted: busy ? null : (_) => _send(),
                decoration: InputDecoration(
                  hintText: l10n.typeHint,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.send),
                    tooltip: l10n.send,
                    onPressed: busy ? null : _send,
                  ),
                ),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.filledTonal(
                icon: const Icon(Icons.lightbulb_outline),
                tooltip: l10n.hints,
                onPressed: _showHints,
              ),
              IconButton.filled(
                iconSize: 36,
                padding: const EdgeInsets.all(20),
                icon: Icon(listening ? Icons.stop : Icons.mic),
                tooltip: listening ? l10n.micStop : l10n.micStart,
                onPressed: busy ? null : _session.tapMic,
              ),
              IconButton.filledTonal(
                icon: const Icon(Icons.keyboard_outlined),
                tooltip: l10n.typeInstead,
                isSelected: _typing,
                onPressed: () => setState(() => _typing = !_typing),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
