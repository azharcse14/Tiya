enum ModelKind { asr, vad, llm }

/// One entry of `assets/models.json`.
class ModelSpec {
  const ModelSpec({
    required this.id,
    required this.kind,
    required this.title,
    required this.url,
    required this.sizeBytes,
    required this.sha256,
    required this.minRamGB,
    required this.license,
    this.mirrorUrl,
    this.gzipped = false,
  });

  final String id;
  final ModelKind kind;
  final String title;
  final Uri url;
  final Uri? mirrorUrl;

  /// The download is gzip; [sizeBytes] and [sha256] describe the compressed file.
  final bool gzipped;
  final int sizeBytes;
  final String sha256;
  final int minRamGB;
  final String license;
}

sealed class ModelState {
  const ModelState();
}

class NotInstalled extends ModelState {
  const NotInstalled();
}

class Downloading extends ModelState {
  const Downloading(this.received, this.total);
  final int received;
  final int total;
}

class Verifying extends ModelState {
  const Verifying();
}

class Installed extends ModelState {
  const Installed();
}

class Failed extends ModelState {
  const Failed(this.reason);
  final String reason;
}

abstract interface class ModelManager {
  List<ModelSpec> get catalog;
  Stream<ModelState> watch(String id);
  Future<ModelSpec?> recommend();
  Future<void> download(String id, {bool wifiOnly = true});
  Future<void> cancel(String id);
  Future<void> delete(String id);
  Future<void> importFile(String id, String path);
}
