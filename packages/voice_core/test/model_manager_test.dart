import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_core/voice_core.dart';

/// Writes [bytes] per URL, or fails when there are none.
class _ScriptedFetcher implements Fetcher {
  _ScriptedFetcher(this.directory, this.bytes);
  final Directory directory;
  final Map<String, List<int>> bytes;
  final fetched = <String>[];
  final cancelled = <String>[];
  bool hold = false;
  late void Function(String, FetchUpdate) report;

  @override
  Future<void> start(void Function(String, FetchUpdate) onUpdate) async =>
      report = onUpdate;

  @override
  Future<void> fetch(
    String name,
    Uri url, {
    required int size,
    required bool wifiOnly,
  }) async {
    fetched.add('$url wifi=$wifiOnly');
    if (hold) return;
    final data = bytes['$url'];
    if (data == null) {
      report(name, const FetchFailed());
    } else {
      await File('${directory.path}/$name').writeAsBytes(data);
      report(name, const FetchDone());
    }
  }

  @override
  Future<void> cancel(String filename) async => cancelled.add(filename);
}

void main() {
  final plain = List.generate(5000, (i) => i % 251);
  final zipped = gzip.encode(plain);

  ModelSpec spec(
    String id, {
    List<int>? content,
    bool gz = false,
    String? mirror,
    int ram = 4,
    int? size,
  }) {
    final bytes = content ?? (gz ? zipped : plain);
    return ModelSpec(
      id: id,
      kind: ModelKind.llm,
      title: id,
      url: Uri.parse('https://x.test/$id.litertlm${gz ? '.gz' : ''}'),
      mirrorUrl: mirror == null ? null : Uri.parse(mirror),
      gzipped: gz,
      unpackedBytes: gz ? plain.length : null,
      sizeBytes: size ?? bytes.length,
      sha256: '${sha256.convert(bytes)}',
      minRamGB: ram,
      license: 'Apache-2.0',
    );
  }

  late Directory dir;
  late _ScriptedFetcher fetcher;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('tiya_models');
    fetcher = _ScriptedFetcher(dir, {});
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<LocalModelManager> open(
    List<ModelSpec> catalog, {
    int free = 1 << 40,
    int ram = 8,
  }) => LocalModelManager.open(
    catalog: catalog,
    directory: dir,
    fetcher: fetcher,
    device: () async => (ramGB: ram, freeBytes: free),
  );

  Future<ModelState> settled(ModelManager manager, String id) => manager
      .watch(id)
      .firstWhere((s) => s is Installed || s is Failed)
      .timeout(const Duration(seconds: 10));

  test('verifies, unpacks and leaves only the final file', () async {
    final model = spec('a', gz: true);
    fetcher.bytes['${model.url}'] = zipped;
    final manager = await open([model]);
    await manager.download('a');
    expect(await settled(manager, 'a'), isA<Installed>());
    expect(manager.fileOf(model).readAsBytesSync(), plain);
    expect(dir.listSync(), hasLength(1));
    expect(fetcher.fetched.single, endsWith('wifi=true'));
  });

  test('a wrong hash is rejected and nothing is kept', () async {
    final model = spec('a');
    fetcher.bytes['${model.url}'] = [...plain]..[9] = 0;
    final manager = await open([model]);
    await manager.download('a');
    final state = await settled(manager, 'a');
    expect((state as Failed).reason, ModelFailure.wrongHash);
    expect(dir.listSync(), isEmpty);
  });

  test('tries the mirror once, then reports the failure', () async {
    const mirror = 'https://mirror.test/a.litertlm';
    final model = spec('a', mirror: mirror);
    final manager = await open([model]);
    await manager.download('a');
    final state = await settled(manager, 'a');
    expect((state as Failed).reason, ModelFailure.network);
    expect(fetcher.fetched, hasLength(2));

    fetcher.bytes[mirror] = plain;
    await manager.download('a');
    expect(await settled(manager, 'a'), isA<Installed>());
  });

  test('needs 1.2x the size, plus the unpacked size for gzip', () async {
    final a = spec('a');
    final z = spec('z', gz: true);
    final need = (zipped.length * 1.2).ceil() + plain.length;
    fetcher.hold = true;
    final tight = await open([a, z], free: need - 1);
    await tight.download('z');
    final state = await settled(tight, 'z');
    expect((state as Failed).reason, ModelFailure.noSpace);
    expect(fetcher.fetched, isEmpty);
    final enough = await open([a, z], free: need);
    await enough.download('z');
    expect(await enough.watch('z').first, isA<Downloading>());
  });

  test('picks up a transfer and a finished file from an earlier run', () async {
    final model = spec('a');
    final name = 'a-${model.sha256.substring(0, 8)}.part';
    final first = await open([model]);
    fetcher.report(name, const FetchProgress(0.5));
    final state = await first.watch('a').first;
    expect((state as Downloading).received, plain.length ~/ 2);

    File('${dir.path}/$name').writeAsBytesSync(plain);
    final second = await open([model]);
    expect(await settled(second, 'a'), isA<Installed>());
    final third = await open([model]);
    expect(await third.watch('a').first, isA<Installed>());
  });

  test('cancel wins over late updates', () async {
    final model = spec('a');
    fetcher.hold = true;
    final manager = await open([model]);
    await manager.download('a');
    await manager.cancel('a');
    fetcher.report(fetcher.cancelled.single, const FetchProgress(0.9));
    fetcher.report(fetcher.cancelled.single, const FetchFailed());
    expect(await manager.watch('a').first, isA<NotInstalled>());
  });

  test('import is checked like a download', () async {
    final model = spec('a', mirror: 'https://mirror.test/a');
    final manager = await open([model]);
    final outside = Directory.systemTemp.createTempSync('tiya_import');
    addTearDown(() => outside.deleteSync(recursive: true));
    final bad = File('${outside.path}/bad')..writeAsBytesSync([1, 2, 3]);
    await manager.importFile('a', bad.path);
    final state = await manager.watch('a').first;
    expect((state as Failed).reason, ModelFailure.wrongHash);
    expect(fetcher.fetched, isEmpty);
    final good = File('${outside.path}/good')..writeAsBytesSync(plain);
    await manager.importFile('a', good.path);
    expect(await manager.watch('a').first, isA<Installed>());
    await manager.delete('a');
    expect(dir.listSync(), isEmpty);
  });

  test('recommends the largest model that fits memory and space', () async {
    final catalog = [
      spec('small', ram: 4, size: 100),
      spec('mid', ram: 6, size: 200),
      spec('big', ram: 8, size: 300),
    ];
    Future<String?> pick({required int ram, required int free}) async =>
        (await (await open(catalog, ram: ram, free: free)).recommend())?.id;
    expect(await pick(ram: 8, free: 1000), 'big');
    expect(await pick(ram: 7, free: 1000), 'mid');
    expect(await pick(ram: 8, free: 150), 'small');
    expect(await pick(ram: 3, free: 1000), isNull);
  });

  test('the shipped manifest is complete', () {
    final models = ModelSpec.parseManifest(
      File('../../assets/models.json').readAsStringSync(),
    );
    expect(models.map((m) => m.kind).toSet(), ModelKind.values.toSet());
    for (final m in models) {
      expect(m.url.scheme, 'https');
      expect(m.url.path, matches(RegExp('/resolve/[0-9a-f]{40}/')));
      expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(m.sizeBytes, greaterThan(0));
      expect(m.unpackedBytes != null, m.gzipped);
    }
  });
}
