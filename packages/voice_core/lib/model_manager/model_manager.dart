import 'dart:convert';
import 'dart:io';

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
    this.unpackedBytes,
  });

  factory ModelSpec.fromJson(Map<String, dynamic> json) {
    final mirror = json['mirrorUrl'] as String?;
    return ModelSpec(
      id: json['id'] as String,
      kind: ModelKind.values.byName(json['type'] as String),
      title: json['title'] as String,
      url: Uri.parse(json['url'] as String),
      mirrorUrl: mirror == null ? null : Uri.parse(mirror),
      gzipped: json['compressed'] == 'gzip',
      sizeBytes: json['sizeBytes'] as int,
      unpackedBytes: json['unpackedBytes'] as int?,
      sha256: json['sha256'] as String,
      minRamGB: json['minRamGB'] as int,
      license: json['license'] as String,
    );
  }

  /// Reads `assets/models.json`.
  static List<ModelSpec> parseManifest(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['schema'] != 1) throw const FormatException('unknown schema');
    return [
      for (final model in json['models'] as List)
        ModelSpec.fromJson(model as Map<String, dynamic>),
    ];
  }

  final String id;
  final ModelKind kind;
  final String title;
  final Uri url;
  final Uri? mirrorUrl;

  /// The download is gzip; [sizeBytes] and [sha256] describe the compressed file.
  final bool gzipped;
  final int sizeBytes;

  /// Size after gunzip, when [gzipped].
  final int? unpackedBytes;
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
  final ModelFailure reason;
}

enum ModelFailure {
  noSpace,
  network,

  /// The bytes do not match the manifest's SHA-256.
  wrongHash,
  storage,
}

abstract interface class ModelManager {
  List<ModelSpec> get catalog;
  Stream<ModelState> watch(String id);
  Future<ModelSpec?> recommend();
  Future<void> download(String id, {bool wifiOnly = true});
  Future<void> cancel(String id);
  Future<void> delete(String id);

  /// Where the verified model is once installed.
  File fileOf(ModelSpec model);

  /// Checks the file like a download. Takes it over: the file at [path] is
  /// moved, so pass a copy.
  Future<void> importFile(String id, String path);
}
