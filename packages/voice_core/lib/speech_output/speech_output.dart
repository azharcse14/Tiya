abstract interface class SpeechOutput {
  /// Completes when the sentence has been spoken or [stop] is called.
  Future<void> speak(String sentence);
  Future<void> stop();
}
