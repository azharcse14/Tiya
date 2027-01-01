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
  Stream<SpeechEvent> listen();
  Future<void> stop();
  Future<void> dispose();
}
