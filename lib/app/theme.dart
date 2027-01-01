import 'package:material_ui/material_ui.dart';

ThemeData tiyaTheme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF2E9E5B),
    brightness: brightness,
  ),
);
