// Real downloads on a device, about 4 MB, in a folder of their own:
//
//   flutter test integration_test/model_download_test.dart -d <device>
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tiya/app/model_storage.dart';
import 'package:voice_core/voice_core.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<LocalModelManager> open(ModelSpec model) async {
    final support = await getApplicationSupportDirectory();
    return LocalModelManager.open(
      catalog: [model],
      directory: Directory('${support.path}/download_test'),
      fetcher: BackgroundFetcher(
        support: support,
        cache: await getTemporaryDirectory(),
        folder: 'download_test',
        chunkSize: 1 << 20, // Two chunks.
      ),
      device: readDeviceInfo,
    );
  }

  Future<ModelState> download(ModelManager manager, String id) async {
    await manager.delete(id);
    await manager.download(id, wifiOnly: false);
    return manager
        .watch(id)
        .firstWhere((s) => s is Installed || s is Failed)
        .timeout(const Duration(minutes: 3));
  }

  testWidgets('downloads, joins, verifies and unpacks', (_) async {
    await openModelManager(); // The app's own start-up path works too.
    final vad = ModelSpec.parseManifest(
      await rootBundle.loadString('assets/models.json'),
    ).firstWhere((m) => m.id == 'vad');

    final manager = await open(vad);
    expect(await download(manager, 'vad'), isA<Installed>());
    expect(manager.fileOf(vad).lengthSync(), vad.unpackedBytes);

    // The same file with another expected hash must be refused.
    final strict = await open(
      ModelSpec(
        id: 'bad',
        kind: vad.kind,
        title: vad.title,
        url: vad.url,
        gzipped: true,
        unpackedBytes: vad.unpackedBytes,
        sizeBytes: vad.sizeBytes,
        sha256: '0' * 64,
        minRamGB: 1,
        license: vad.license,
      ),
    );
    final state = await download(strict, 'bad');
    expect((state as Failed).reason, ModelFailure.wrongHash);
    expect(manager.directory.listSync(), hasLength(1));
    await manager.directory.delete(recursive: true);
  });
}
