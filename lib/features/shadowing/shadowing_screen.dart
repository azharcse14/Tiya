import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_core/voice_core.dart';

import '../../app/english.dart';
import '../../app/providers.dart';
import '../../l10n/app_localizations.dart';
import '../conversation/parrot.dart';
import '../scenes/scene.dart';
import 'word_match.dart';

/// Shows a sentence, listens to the user reading it, and marks the words that
/// were recognised. Needs no LLM.
class ShadowingScreen extends ConsumerStatefulWidget {
  const ShadowingScreen({required this.sceneId, super.key});
  final String sceneId;

  @override
  ConsumerState<ShadowingScreen> createState() => _ShadowingScreenState();
}

enum _Status { idle, listening, done, denied, failed }

class _ShadowingScreenState extends ConsumerState<ShadowingScreen> {
  late final SpeechEngine _speech = ref.read(speechEngineProvider);
  late final AppLifecycleListener _lifecycle;
  int _index = 0;
  _Status _status = _Status.idle;
  String _heard = '';

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _speech.stop);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_speech.stop());
    super.dispose();
  }

  Future<void> _tapMic() async {
    if (_status == _Status.listening) return _speech.stop();
    setState(() {
      _status = _Status.listening;
      _heard = '';
    });
    var status = _Status.done;
    final finals = <String>[];
    try {
      await for (final event in _speech.listen()) {
        if (!mounted) return;
        setState(() {
          switch (event) {
            case SpeechPartial():
              _heard = [...finals, event.text].join(' ');
            case SpeechFinal():
              finals.add(event.text);
              _heard = finals.join(' ');
          }
        });
      }
    } on MicDenied {
      status = _Status.denied;
    } on Object catch (e) {
      debugPrint('ShadowingScreen: ${e.runtimeType}');
      status = _Status.failed;
    }
    if (mounted) setState(() => _status = status);
  }

  void _next(int count) {
    if (_index + 1 == count) return context.pop();
    setState(() {
      _index++;
      _status = _Status.idle;
      _heard = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scenes = ref.watch(scenesProvider);
    final scene = scenes.value
        ?.where((s) => s.id == widget.sceneId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shadowing)),
      body: SafeArea(
        child: scene == null
            ? Center(
                child: scenes.isLoading
                    ? const CircularProgressIndicator()
                    : Text(l10n.loadFailed),
              )
            : _body(l10n, scene.sentences),
      ),
    );
  }

  Widget _body(AppLocalizations l10n, List<String> sentences) {
    final text = Theme.of(context).textTheme;
    final number = NumberFormat('0', l10n.localeName);
    final listening = _status == _Status.listening;
    final sentence = sentences[_index];
    final words = sentence.split(' ');
    final matched = matchWords(sentence, _heard);
    final missed = [
      for (final (i, word) in words.indexed)
        if (!matched[i]) word.replaceAll(RegExp(r'[.,?!]'), ''),
    ];
    final status = switch (_status) {
      _Status.idle => l10n.shadowingIdle,
      _Status.listening => l10n.stateListening,
      _Status.denied => l10n.micDeniedShort,
      _Status.failed => l10n.stateError,
      _Status.done when _heard.isEmpty => l10n.heardNothing,
      _Status.done when missed.isEmpty => l10n.shadowingPerfect,
      _Status.done =>
        '${l10n.shadowingScore(number.format(words.length - missed.length), number.format(words.length))}\n'
            '${l10n.shadowingMissed(missed.join(', '))}',
    };
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                '${number.format(_index + 1)}/${number.format(sentences.length)}',
                textAlign: TextAlign.center,
              ),
              SizedBox(
                height: 140,
                child: Parrot(
                  state: listening
                      ? VoiceSessionState.listening
                      : VoiceSessionState.idle,
                ),
              ),
              const SizedBox(height: 16),
              _sentence(sentence, words, matched, text.headlineSmall!),
              if (_heard.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(l10n.shadowingHeard(_heard), textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Semantics(
            liveRegion: true,
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: text.titleMedium,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.filled(
                iconSize: 36,
                padding: const EdgeInsets.all(20),
                icon: Icon(listening ? Icons.stop : Icons.mic),
                tooltip: listening ? l10n.micStop : l10n.micStart,
                onPressed: _tapMic,
              ),
              OutlinedButton(
                onPressed: listening ? null : () => _next(sentences.length),
                child: Text(
                  _index + 1 == sentences.length ? l10n.finish : l10n.next,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Recognised words turn green and bold; after the turn the others are
  /// underlined, so colour is not the only sign.
  Widget _sentence(
    String sentence,
    List<String> words,
    List<bool> matched,
    TextStyle style,
  ) {
    final colors = Theme.of(context).colorScheme;
    final showMissed = _status == _Status.done && _heard.isNotEmpty;
    return Semantics(
      attributedLabel: englishLabel(sentence),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            for (final (i, word) in words.indexed) ...[
              if (i > 0) const TextSpan(text: ' '),
              TextSpan(
                text: word,
                style: matched[i]
                    ? TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      )
                    : showMissed
                    ? TextStyle(
                        color: colors.error,
                        decoration: TextDecoration.underline,
                      )
                    : null,
              ),
            ],
          ],
        ),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}
