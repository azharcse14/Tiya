abstract interface class ReplyEngine {
  Future<void> load(String modelId);

  /// Sampling left unset uses the model's own defaults. With [jsonSchema] the
  /// replies are held to it where the phone can do that; check them anyway.
  Future<void> startChat({
    required String system,
    double? temperature,
    int? topK,
    double? topP,
    Map<String, Object?>? jsonSchema,
  });
  Stream<String> send(String userText);
  Future<void> cancel();
  Future<void> dispose();
}

/// The model file could not be started, for example for lack of memory.
class ReplyLoadFailed implements Exception {
  const ReplyLoadFailed();
}
