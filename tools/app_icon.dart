// Draws the app icons from the parrot in the app. Developer only:
//
//   flutter test tools/app_icon.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiya/features/conversation/parrot.dart';
import 'package:voice_core/voice_core.dart';

const _background = Color(0xFFDDF3D0);

void main() {
  testWidgets('draw icons', (tester) async {
    tester.view
      ..physicalSize = const Size(1024, 1024)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    /// [zoom] 1 shows the head across the whole picture.
    Future<void> draw(String path, int size, double zoom, Color color) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Theme(
            data: ThemeData(),
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: color,
                child: Center(
                  child: Transform.scale(
                    scale: zoom,
                    child: const ClipRect(
                      child: OverflowBox(
                        alignment: Alignment(0, -0.97),
                        maxWidth: 1700,
                        maxHeight: 1870,
                        child: SizedBox(
                          width: 1700,
                          height: 1870,
                          child: Parrot(state: VoiceSessionState.idle),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: size / 1024);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(path).writeAsBytes(png!.buffer.asUint8List());
      });
    }

    const res = 'android/app/src/main/res';
    for (final (name, scale) in [
      ('mdpi', 1.0),
      ('hdpi', 1.5),
      ('xhdpi', 2.0),
      ('xxhdpi', 3.0),
      ('xxxhdpi', 4.0),
    ]) {
      final folder = '$res/mipmap-$name';
      await draw(
        '$folder/ic_launcher.png',
        (48 * scale).round(),
        1,
        _background,
      );
      // Launchers cut off the outer third of an adaptive icon.
      await draw(
        '$folder/ic_launcher_foreground.png',
        (108 * scale).round(),
        0.66,
        Colors.transparent,
      );
    }
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents = jsonDecode(File('$ios/Contents.json').readAsStringSync());
    for (final image in (contents as Map)['images'] as List) {
      final points = double.parse((image['size'] as String).split('x').first);
      final scale = int.parse((image['scale'] as String)[0]);
      await draw(
        '$ios/${image['filename']}',
        (points * scale).round(),
        1,
        _background,
      );
    }
  });
}
