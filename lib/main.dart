import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/database.dart';
import 'app/model_storage.dart';
import 'app/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final models = await openModelManager();
  final ready = await isSetUp(models);
  final database = AppDatabase();
  final settings = await Settings.read(database);
  runApp(
    ProviderScope(
      overrides: [
        modelManagerProvider.overrideWithValue(models),
        databaseProvider.overrideWithValue(database),
        savedSettingsProvider.overrideWithValue(settings),
        startsSetUpProvider.overrideWithValue(ready),
      ],
      child: const TiyaApp(),
    ),
  );
}
