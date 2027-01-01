import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/model_storage.dart';
import 'app/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final models = await openModelManager();
  final ready = await isSetUp(models);
  runApp(
    ProviderScope(
      overrides: [
        modelManagerProvider.overrideWithValue(models),
        startsSetUpProvider.overrideWithValue(ready),
      ],
      child: const TiyaApp(),
    ),
  );
}
