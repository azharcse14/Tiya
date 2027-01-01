import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

class TiyaApp extends StatelessWidget {
  const TiyaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Tiya',
    theme: tiyaTheme(Brightness.light),
    darkTheme: tiyaTheme(Brightness.dark),
    routerConfig: router,
  );
}
