import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:voice_core/voice_core.dart';

Future<DeviceInfo> readDeviceInfo() async {
  final plugin = DeviceInfoPlugin();
  final (ramMB, free) = Platform.isAndroid
      ? await plugin.androidInfo.then(
          (i) => (i.physicalRamSize, i.freeDiskSize),
        )
      : await plugin.iosInfo.then((i) => (i.physicalRamSize, i.freeDiskSize));
  // The system keeps part of the memory: a "6 GB" phone reports about 5.5.
  return (ramGB: (ramMB / 1024).ceil(), freeBytes: free);
}

Future<ModelManager> openModelManager() async {
  final support = await getApplicationSupportDirectory();
  final directory = await Directory('${support.path}/models')
      .create(recursive: true);
  if (Platform.isIOS) {
    // Android does this with the backup rules in its manifest.
    await const MethodChannel('tiya/storage')
        .invokeMethod<void>('excludeFromBackup', directory.path);
  }
  return LocalModelManager.open(
    catalog: ModelSpec.parseManifest(
      await rootBundle.loadString('assets/models.json'),
    ),
    directory: directory,
    fetcher: BackgroundFetcher(
      support: support,
      cache: await getTemporaryDirectory(),
    ),
    device: readDeviceInfo,
  );
}
