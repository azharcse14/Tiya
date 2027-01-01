// Shadowing mode with the real recogniser, on a device. FIXTURES is the URL of
// a folder with asr.tzf, vad.onnx and a.wav (16 kHz mono PCM16), in which
// somebody reads the first sentence of the job interview:
//
//   python3 -m http.server 8099 --bind 127.0.0.1   # in that folder
//   adb reverse tcp:8099 tcp:8099                  # Android only
//   flutter test integration_test/speech_test.dart -d <device> \
//     --dart-define=FIXTURES=http://127.0.0.1:8099
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tiya/app/app.dart';
import 'package:tiya/app/providers.dart';
import 'package:voice_core/fakes/fakes.dart';
import 'package:voice_core/voice_core.dart';

const _fixtures = String.fromEnvironment('FIXTURES');

/// Plays the file at the speed of a real microphone, then silence.
class _WavMicrophone implements Microphone {
  _WavMicrophone(this.wav);
  final Uint8List wav;
  bool _on = false;

  @override
  Future<Stream<Uint8List>> start() async {
    _on = true;
    return Stream.periodic(const Duration(milliseconds: 100), (i) {
      final at = 44 + i * 3200;
      return at + 3200 <= wav.length
          ? Uint8List.sublistView(wav, at, at + 3200)
          : Uint8List(3200);
    }).takeWhile((_) => _on);
  }

  @override
  Future<void> stop() async => _on = false;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a sentence read aloud is recognised', (tester) async {
    final temp = await getTemporaryDirectory();
    Future<File> fetch(String name) async {
      final client = HttpClient();
      final response = await (await client.getUrl(
        Uri.parse('$_fixtures/$name'),
      )).close();
      final file = File('${temp.path}/$name');
      await response.pipe(file.openWrite());
      client.close();
      return file;
    }

    final engine = TinyAsrEngine(
      microphone: _WavMicrophone(await (await fetch('a.wav')).readAsBytes()),
    );
    final loading = Stopwatch()..start();
    await engine.load(
      modelPath: (await fetch('asr.tzf')).path,
      vadPath: (await fetch('vad.onnx')).path,
      language: 'en',
    );
    debugPrint('fetched and loaded in ${loading.elapsedMilliseconds} ms');

    final events = await engine.listen().toList();
    expect(events.whereType<SpeechPartial>(), isNotEmpty);
    final words = [
      for (final event in events.whereType<SpeechFinal>()) ...event.words,
    ];
    expect(words.map((w) => w.word.toLowerCase()), contains('customer'));
    expect(words.last.end, greaterThan(const Duration(seconds: 2)));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          modelManagerProvider.overrideWith(
            (_) => FakeModelManager(installed: {'asr-en', 'vad'}),
          ),
          startsSetUpProvider.overrideWithValue(true),
          speechEngineProvider.overrideWithValue(engine),
        ],
        child: const TiyaApp(),
      ),
    );
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 150 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    await waitFor(find.text('চাকরির ইন্টারভিউ'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('চাকরির ইন্টারভিউ'));
    await waitFor(find.byTooltip('কথা বলা শুরু করুন'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('কথা বলা শুরু করুন'));
    await waitFor(find.textContaining('দারুণ'));
    await tester.pump(const Duration(seconds: 1));
    debugPrint('result is on screen');
    await Future<void>.delayed(const Duration(seconds: 8));
    await engine.dispose();
  });
}
