abstract interface class SpeechOutput {
  Future<void> speak(String sentence);
  Future<void> stop();
}
