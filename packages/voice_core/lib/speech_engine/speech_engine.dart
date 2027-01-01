sealed class SpeechEvent {}

/// Text that may still change; replaces the previous partial.
class SpeechPartial extends SpeechEvent {
  SpeechPartial(this.text);
  final String text;
}

class SpeechFinal extends SpeechEvent {
  SpeechFinal(this.text, this.words);
  final String text;
  final List<WordTiming> words;
}

class WordTiming {
  WordTiming(this.word, this.start, this.end);
  final String word;
  final Duration start;
  final Duration end;
}

abstract interface class SpeechEngine {
  Future<void> load({
    required String modelPath,
    required String vadPath,
    required String language,
  });

  /// Turns the mic on. The stream closes when the speaker has finished or
  /// after [stop]. Without permission its only event is the error [MicDenied].
  Stream<SpeechEvent> listen();

  /// Turns the mic off. [listen] emits what was heard as a last [SpeechFinal],
  /// then closes. Does nothing when not listening.
  Future<void> stop();
  Future<void> dispose();
}

/// The user has not allowed the microphone.
class MicDenied implements Exception {
  const MicDenied();
}
