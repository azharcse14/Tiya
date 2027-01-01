abstract interface class SpeechOutput {
  Future<void> speak(String sentence);
  Future<void> stop();

  /// A call or another app took the sound, or the headphones were unplugged,
  /// while a sentence was spoken. That sentence has been cut off; the next one
  /// should not follow by itself.
  Stream<void> get interruptions;
}
