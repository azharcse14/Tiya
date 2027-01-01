import 'dart:async';
import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

import 'speech_output.dart';

typedef SpeechStyle = ({String language, double speed});

/// [SpeechOutput] on the phone's own voices. Without an English voice nothing
/// is spoken and [speak] returns at once, so the captions carry on.
class SystemSpeechOutput implements SpeechOutput {
  /// [style] is read before each sentence.
  SystemSpeechOutput(this._style) {
    _tts
      ..setCompletionHandler(_finish)
      ..setCancelHandler(_finish)
      ..setErrorHandler((_) => _finish());
  }

  final SpeechStyle Function() _style;
  final _tts = FlutterTts();
  Completer<void>? _speaking;

  void _finish() {
    final speaking = _speaking;
    _speaking = null;
    if (speaking != null && !speaking.isCompleted) speaking.complete();
  }

  /// Which of [languages] the phone can speak.
  Future<List<String>> available(List<String> languages) async => [
    for (final language in languages)
      if (await _tts.isLanguageAvailable(language) == true) language,
  ];

  @override
  Future<void> speak(String sentence) async {
    await stop();
    final speaking = _speaking = Completer<void>();
    final style = _style();
    if (Platform.isIOS) {
      // The recorder leaves its own category behind; this one also plays with
      // the silent switch on.
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }
    final ready = await _tts.setLanguage(style.language) == 1;
    await _tts.setSpeechRate(style.speed / 2); // 0.5 is normal speed.
    if (speaking.isCompleted) return;
    if (!ready || await _tts.speak(sentence, focus: true) != 1) {
      return _finish();
    }
    // A voice engine that never answers must not block the conversation.
    await speaking.future.timeout(
      const Duration(seconds: 10) +
          const Duration(milliseconds: 250) * sentence.length,
      onTimeout: stop,
    );
  }

  /// Returns once the sound has stopped, so the mic can open after it.
  @override
  Future<void> stop() async {
    final speaking = _speaking;
    if (speaking == null) return;
    await _tts.stop();
    await speaking.future.timeout(
      const Duration(milliseconds: 500),
      onTimeout: () {
        if (_speaking == speaking) _finish();
      },
    );
  }
}
