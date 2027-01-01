import 'dart:async';

import 'package:flutter/foundation.dart';

import '../reply_engine/reply_engine.dart';
import '../reply_engine/reply_text.dart';
import '../speech_engine/speech_engine.dart';
import '../speech_output/speech_output.dart';
import 'voice_session_state.dart';

enum Speaker { user, character }

class ChatTurn {
  const ChatTurn(this.speaker, this.text, [this.words = const []]);
  final Speaker speaker;
  final String text;

  /// Empty for character turns and typed input.
  final List<WordTiming> words;
}

/// Runs one tap-to-talk conversation. Engines are borrowed, not disposed.
class VoiceSession extends ChangeNotifier {
  VoiceSession({
    required this.speech,
    required this.reply,
    required this.output,
    required this.system,
    required this.opening,
    required this.closing,
    required this.maxTurns,
  }) {
    _interruptions = output.interruptions.listen((_) => interrupt());
  }

  late final StreamSubscription<void> _interruptions;

  final SpeechEngine speech;
  final ReplyEngine reply;
  final SpeechOutput output;
  final String system;
  final String opening;
  final String closing;
  final int maxTurns;

  VoiceSessionState _state = VoiceSessionState.idle;
  VoiceSessionState get state => _state;

  final List<ChatTurn> _turns = [];
  List<ChatTurn> get turns => List.unmodifiable(_turns);
  int get userTurns => _turns.where((t) => t.speaker == Speaker.user).length;

  /// Live transcript while listening.
  String get partial => _partial;
  String _partial = '';

  /// The last listen ended without any words.
  bool get heardNothing => _heardNothing;
  bool _heardNothing = false;

  /// The last listen failed because the mic is not allowed.
  bool get micDenied => _micDenied;
  bool _micDenied = false;

  /// The last error was that the reply model could not be started.
  bool get replyUnavailable => _replyUnavailable;
  bool _replyUnavailable = false;

  /// The character has said goodbye; no more input is taken.
  bool get finished => _finished;
  bool _finished = false;

  /// Sentences of both sides, to catch a small model that copies them.
  final _said = <String>{};

  /// Each new action takes a new number; older async work sees it and stops.
  int _run = 0;
  bool _disposed = false;

  Future<void> start() => _guard(++_run, (run) async {
    _turns.add(ChatTurn(Speaker.character, opening));
    _isCopy(opening);
    _set(VoiceSessionState.speaking);
    // The model may take seconds to load; the opening fills that time.
    final ready = reply.startChat(system: system, temperature: 0.7);
    ready.ignore(); // When the user moves on, `send` reports it.
    await output.speak(opening);
    if (run != _run) return;
    _set(VoiceSessionState.thinking);
    await ready;
  });

  Future<void> tapMic() async {
    switch (_state) {
      case VoiceSessionState.thinking:
        return;
      case VoiceSessionState.listening:
        return speech.stop();
      case VoiceSessionState.speaking:
        final run = ++_run;
        await _guard(run, (_) => _silence(), idleAfter: false);
        if (run != _run) return;
      case VoiceSessionState.idle || VoiceSessionState.error:
    }
    if (_finished) return _set(VoiceSessionState.idle);
    await _guard(++_run, _listen);
  }

  /// Typed input, for when the mic is denied or speaking is not possible.
  Future<void> sendText(String text) async {
    if (text.trim().isEmpty || _finished) return;
    if (_state == VoiceSessionState.thinking) return;
    await interrupt();
    await _guard(
      ++_run,
      (run) => _answer(run, ChatTurn(Speaker.user, text.trim())),
    );
  }

  /// Stops the mic, generation and speech, for example when the app is hidden.
  Future<void> interrupt() async {
    final run = ++_run;
    await _guard(run, (_) async {
      await speech.stop();
      await _silence();
    });
  }

  Future<void> _silence() async {
    await output.stop();
    await reply.cancel();
  }

  Future<void> _listen(int run) async {
    _partial = '';
    _heardNothing = false;
    _micDenied = false;
    _set(VoiceSessionState.listening);
    final words = <WordTiming>[];
    final text = <String>[];
    final events = speech.listen().handleError(
      (Object _) => _micDenied = run == _run,
      test: (e) => e is MicDenied,
    );
    await for (final event in events) {
      if (run != _run) return;
      switch (event) {
        case SpeechPartial():
          _partial = [...text, event.text].join(' ');
        case SpeechFinal():
          if (event.text.trim().isNotEmpty) text.add(event.text.trim());
          words.addAll(event.words);
          _partial = text.join(' ');
      }
      notifyListeners();
    }
    if (run != _run) return;
    _partial = '';
    if (text.isEmpty) {
      _heardNothing = !_micDenied;
      return;
    }
    await _answer(run, ChatTurn(Speaker.user, text.join(' '), words));
  }

  Future<void> _answer(int run, ChatTurn turn) async {
    _heardNothing = false;
    _micDenied = false;
    _turns.add(turn);
    _isCopy(turn.text);
    _set(VoiceSessionState.thinking);

    final last = userTurns >= maxTurns;
    final sentences = last
        ? Stream.value(closing)
        : splitSentences(reply.send(turn.text));
    var spoken = '';
    await for (final sentence in _withoutCopies(sentences)) {
      if (run != _run) return;
      if (spoken.isEmpty) {
        _turns.add(ChatTurn(Speaker.character, spoken = sentence));
      } else {
        _turns.last = ChatTurn(Speaker.character, spoken = '$spoken $sentence');
      }
      if (last) _finished = true;
      _set(VoiceSessionState.speaking);
      await output.speak(sentence);
      if (run != _run) return;
    }
    if (spoken.isEmpty) throw StateError('empty reply');
  }

  /// Drops sentences that somebody already said, unless nothing else comes.
  Stream<String> _withoutCopies(Stream<String> sentences) async* {
    String? copy;
    var any = false;
    await for (final sentence in sentences) {
      if (_isCopy(sentence)) {
        copy = sentence;
      } else {
        any = true;
        yield sentence;
      }
    }
    if (!any && copy != null) yield copy;
  }

  /// Whether all of [text] was said before; remembers it. Short sentences
  /// such as "That is great!" may come again.
  bool _isCopy(String text) {
    var copy = true;
    for (final sentence in text.split(RegExp(r'(?<=[.!?])\s+'))) {
      final words = sentence
          .toLowerCase()
          .replaceAll(RegExp("[^a-z0-9' ]"), '')
          .trim();
      if (_said.add(words) || words.split(' ').length < 4) copy = false;
    }
    return copy;
  }

  Future<void> _guard(
    int run,
    Future<void> Function(int run) action, {
    bool idleAfter = true,
  }) async {
    try {
      await action(run);
      if (idleAfter && run == _run) _set(VoiceSessionState.idle);
    } on Object catch (e) {
      // The type only: messages could contain conversation text.
      debugPrint('VoiceSession: ${e.runtimeType}');
      if (run != _run) return;
      _replyUnavailable = e is ReplyLoadFailed;
      _set(VoiceSessionState.error);
    }
  }

  void _set(VoiceSessionState value) {
    if (_disposed) return;
    _state = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _interruptions.cancel();
    // When idle, the reply engine may already work for the next screen.
    if (_state != VoiceSessionState.idle) interrupt();
    _disposed = true;
    super.dispose();
  }
}
