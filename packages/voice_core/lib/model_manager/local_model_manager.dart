import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import 'fetcher.dart';
import 'model_manager.dart';

typedef DeviceInfo = ({int ramGB, int freeBytes});

/// Keeps models in [directory]. A model's final file exists only after its
/// SHA-256 matched, so finding the file means it is installed.
class LocalModelManager implements ModelManager {
  LocalModelManager._(
    this.catalog,
    this.directory,
    this._fetcher,
    this._device,
  );

  /// [directory] must be where [fetcher] writes.
  static Future<LocalModelManager> open({
    required List<ModelSpec> catalog,
    required Directory directory,
    required Fetcher fetcher,
    required Future<DeviceInfo> Function() device,
  }) async {
    final manager = LocalModelManager._(catalog, directory, fetcher, device);
    await manager._open();
    return manager;
  }

  @override
  final List<ModelSpec> catalog;
  final Directory directory;
  final Fetcher _fetcher;
  final Future<DeviceInfo> Function() _device;

  final _states = <String, ModelState>{};
  final _changes = StreamController<String>.broadcast();
  final _wifiOnly = <String, bool>{};
  final _onMirror = <String>{};

  /// Late updates of a cancelled transfer are ignored.
  final _cancelled = <String>{};

  // The hash is in the name, so a new version of a model is a new file.
  String _name(ModelSpec m) => '${m.id}-${m.sha256.substring(0, 8)}';
  String _partName(ModelSpec m) => '${_name(m)}.part';
  File _part(ModelSpec m) => File('${directory.path}/${_partName(m)}');

  /// Where the verified model is once installed.
  File fileOf(ModelSpec m) {
    final name = m.url.pathSegments.last;
    final plain = m.gzipped ? name.replaceFirst(RegExp(r'\.gz$'), '') : name;
    return File(
      '${directory.path}/${_name(m)}${plain.substring(plain.lastIndexOf('.'))}',
    );
  }

  ModelSpec _spec(String id) => catalog.firstWhere((m) => m.id == id);
  ModelState _state(String id) => _states[id] ?? const NotInstalled();

  void _set(String id, ModelState state) {
    _states[id] = state;
    _changes.add(id);
  }

  Future<void> _open() async {
    await directory.create(recursive: true);
    for (final model in catalog) {
      if (fileOf(model).existsSync()) _states[model.id] = const Installed();
    }
    await _fetcher.start(_onUpdate);
    for (final model in catalog) {
      // Finished while the app was closed, or closed while checking.
      if (_part(model).existsSync()) unawaited(_finish(model));
    }
  }

  void _onUpdate(String filename, FetchUpdate update) {
    final model = catalog.where((m) => _partName(m) == filename).firstOrNull;
    if (model == null ||
        _state(model.id) is Installed ||
        _cancelled.contains(model.id)) {
      return;
    }
    switch (update) {
      case FetchProgress(:final fraction):
        if (_state(model.id) is Verifying) return;
        _set(
          model.id,
          Downloading((model.sizeBytes * fraction).round(), model.sizeBytes),
        );
      case FetchDone():
        // A replay of a file already handled.
        if (!_part(model).existsSync() && _state(model.id) is! Downloading) {
          return;
        }
        unawaited(_finish(model));
      case FetchFailed():
        unawaited(_failOrMirror(model, ModelFailure.network));
    }
  }

  @override
  Stream<ModelState> watch(String id) => Stream.multi((out) {
    out.add(_state(id));
    final sub = _changes.stream
        .where((changed) => changed == id)
        .listen((_) => out.add(_state(id)));
    out.onCancel = sub.cancel;
  });

  /// The largest LLM that fits the phone's memory and free space, or null.
  @override
  Future<ModelSpec?> recommend() async {
    final device = await _device();
    final fits = catalog.where(
      (m) =>
          m.kind == ModelKind.llm &&
          m.minRamGB <= device.ramGB &&
          (_state(m.id) is Installed || _spaceFor(m) <= device.freeBytes),
    );
    return fits.fold<ModelSpec?>(
      null,
      (best, m) => best == null || m.sizeBytes > best.sizeBytes ? m : best,
    );
  }

  static int _spaceFor(ModelSpec m) =>
      (m.sizeBytes * 1.2).ceil() + (m.unpackedBytes ?? 0);

  @override
  Future<void> download(String id, {bool wifiOnly = true}) async {
    final model = _spec(id);
    if (_state(id) case Downloading() || Verifying() || Installed()) return;
    _set(id, Downloading(0, model.sizeBytes));
    _wifiOnly[id] = wifiOnly;
    _onMirror.remove(id);
    _cancelled.remove(id);
    final space = (await _device()).freeBytes;
    if (_state(id) is! Downloading) return; // Cancelled meanwhile.
    if (space < _spaceFor(model)) {
      return _set(id, const Failed(ModelFailure.noSpace));
    }
    await _fetch(model, model.url);
  }

  Future<void> _fetch(ModelSpec model, Uri url) => _fetcher.fetch(
    _partName(model),
    url,
    size: model.sizeBytes,
    wifiOnly: _wifiOnly[model.id] ?? true,
  );

  Future<void> _failOrMirror(ModelSpec model, ModelFailure reason) async {
    if (_cancelled.contains(model.id)) return;
    final mirror = model.mirrorUrl;
    if (mirror != null && _onMirror.add(model.id)) {
      _set(model.id, Downloading(0, model.sizeBytes));
      return _fetch(model, mirror);
    }
    _set(model.id, Failed(reason));
  }

  /// Checks the finished download and puts it in place.
  Future<void> _finish(ModelSpec model) async {
    if (_state(model.id) is Verifying) return;
    _set(model.id, const Verifying());
    final part = _part(model);
    final target = fileOf(model);
    final (path, out, hash, gz) = (
      part.path,
      target.path,
      model.sha256,
      model.gzipped,
    );
    ModelFailure? failure;
    try {
      final ok = await Isolate.run(() => _install(path, out, hash, gz));
      if (!ok) failure = ModelFailure.wrongHash;
    } on FileSystemException {
      failure = ModelFailure.storage;
    }
    if (part.existsSync()) await part.delete();
    if (_state(model.id) is! Verifying) {
      // Cancelled meanwhile.
      if (target.existsSync()) await target.delete();
      return;
    }
    if (failure == null) return _set(model.id, const Installed());
    await _failOrMirror(model, failure);
  }

  static Future<bool> _install(
    String part,
    String target,
    String sha,
    bool gz,
  ) async {
    final digest = await sha256.bind(File(part).openRead()).first;
    if ('$digest' != sha.toLowerCase()) return false;
    if (!gz) {
      await File(part).rename(target);
      return true;
    }
    final unpacked = File('$target.tmp');
    await File(part)
        .openRead()
        .transform(gzip.decoder)
        .pipe(unpacked.openWrite());
    await unpacked.rename(target);
    return true;
  }

  @override
  Future<void> cancel(String id) => delete(id);

  @override
  Future<void> delete(String id) async {
    final model = _spec(id);
    final verifying = _state(id) is Verifying;
    _cancelled.add(id);
    _set(id, const NotInstalled());
    await _fetcher.cancel(_partName(model));
    if (verifying) return; // _finish removes its own files.
    for (final file in [_part(model), fileOf(model)]) {
      if (file.existsSync()) await file.delete();
    }
  }

  @override
  Future<void> importFile(String id, String path) async {
    final model = _spec(id);
    if (_state(id) case Verifying() || Installed()) return;
    if (_state(id) is Downloading) await _fetcher.cancel(_partName(model));
    _cancelled.remove(id);
    _onMirror.add(id); // A bad import must not start a download.
    try {
      await File(path).rename(_part(model).path);
    } on FileSystemException {
      return _set(id, const Failed(ModelFailure.storage));
    }
    await _finish(model);
  }
}
