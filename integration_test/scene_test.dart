// A complete scene on a device: real recogniser, LLM and voice. Only the
// microphone is replaced, by files. FIXTURES as in speech_test.dart, with
// also b.wav, c.wav and the LLM file:
//
//   flutter test integration_test/scene_test.dart -d <device> \
//     --dart-define=FIXTURES=http://127.0.0.1:8099 \
//     --dart-define=LLM=qwen3.litertlm
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tiya/app/app.dart';
import 'package:tiya/app/database.dart';
import 'package:tiya/app/providers.dart';
import 'package:voice_core/fakes/fakes.dart';
import 'package:voice_core/voice_core.dart';

const _fixtures = String.fromEnvironment('FIXTURES');
const _llm = String.fromEnvironment('LLM');

bool _micOn = false;
final _problems = <String>[];

/// Plays one file per turn at normal speed, then silence.
class _WavMicrophone implements Microphone {
  _WavMicrophone(this.files);
  final List<Uint8List> files;
  int _next = 0;

  @override
  Future<Stream<Uint8List>> start() async {
    _micOn = true;
    final wav = files[_next++ % files.length];
    return Stream.periodic(const Duration(milliseconds: 100), (i) {
      final at = 44 + i * 3200;
      return at + 3200 <= wav.length
          ? Uint8List.sublistView(wav, at, at + 3200)
          : Uint8List(3200);
    }).takeWhile((_) => _micOn);
  }

  @override
  Future<void> stop() async => _micOn = false;
}

/// The real voice; notes when it overlaps with the mic.
class _Voice extends SystemSpeechOutput {
  _Voice() : super(() => (language: 'en-US', speed: 1));

  @override
  Future<void> speak(String sentence) async {
    if (_micOn) _problems.add('speaking while the mic is on');
    final time = Stopwatch()..start();
    await super.speak(sentence);
    // ignore: avoid_print
    print('Tiya (${time.elapsedMilliseconds} ms): $sentence');
    if (time.elapsedMilliseconds < 300) _problems.add('not spoken: $sentence');
    if (_micOn) _problems.add('the mic went on while speaking');
  }
}

class _Models extends FakeModelManager {
  _Models(this.llm) : super(installed: {'asr-en', 'vad', 'llm-light'});
  final File llm;
  @override
  File fileOf(ModelSpec model) => llm;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('eight turns, the mic is never on while Tiya speaks', (
    tester,
  ) async {
    final folder = await getApplicationSupportDirectory();
    Future<File> fetch(String name) async {
      final client = HttpClient();
      final response = await (await client.getUrl(
        Uri.parse('$_fixtures/$name'),
      )).close();
      final file = File('${folder.path}/test_$name');
      await response.pipe(file.openWrite());
      client.close();
      return file;
    }

    final llm = await fetch(_llm);
    addTearDown(llm.delete);
    final speech = TinyAsrEngine(
      microphone: _WavMicrophone([
        for (final name in ['a.wav', 'b.wav', 'c.wav'])
          await (await fetch(name)).readAsBytes(),
      ]),
    );
    await speech.load(
      modelPath: (await fetch('asr.tzf')).path,
      vadPath: (await fetch('vad.onnx')).path,
      language: 'en',
    );

    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(database),
          modelManagerProvider.overrideWith((_) => _Models(llm)),
          startsSetUpProvider.overrideWithValue(true),
          speechEngineProvider.overrideWithValue(speech),
          speechOutputProvider.overrideWith((_) => _Voice()),
        ],
        child: const TiyaApp(),
      ),
    );
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 900 && finder.evaluate().isEmpty; i++) {
        if (find.textContaining('সমস্যা').evaluate().isNotEmpty) break;
        if (find.textContaining('চালু করা যায়নি').evaluate().isNotEmpty) break;
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    await waitFor(find.text('চাকরির ইন্টারভিউ'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('চাকরির ইন্টারভিউ'));
    await tester.pump(const Duration(seconds: 1));
    for (var turn = 1; turn <= 8; turn++) {
      await waitFor(find.text('মাইকে চাপ দিয়ে কথা বলুন'));
      debugPrint('turn $turn');
      await tester.tap(find.byTooltip('কথা বলা শুরু করুন'));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await waitFor(find.text('ফিডব্যাক দেখুন'));
    expect(_problems, isEmpty);

    // Feedback: the same model checks what was said.
    await tester.tap(find.text('ফিডব্যাক দেখুন'));
    await waitFor(find.textContaining('টিয়া আপনার বাক্যগুলো দেখছে'));
    final review = Stopwatch()..start();
    for (
      var i = 0;
      i < 900 && find.textContaining('দেখছে').evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    debugPrint('review: ${review.elapsedMilliseconds} ms');
    expect(find.textContaining('দেখছে'), findsNothing);
    expect(find.text('বাক্যগুলো দেখা যায়নি'), findsNothing);
    final session = await database.select(database.sessions).getSingle();
    debugPrint('$session');
    expect(session.wpm, inInclusiveRange(60, 300));
    for (final c in await database.select(database.corrections).get()) {
      debugPrint('${c.original} -> ${c.corrected}');
    }

    // Cutting Tiya off: both engines stop at once and work again after it.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TiyaApp)),
    );
    final reply = container.read(replyEngineProvider);
    await reply.startChat(system: 'You are a friendly person.');
    final cut = reply.send('Tell me a long story.');
    await for (final _ in cut) {
      await reply.cancel();
      break;
    }
    expect((await reply.send('Where do you live?').join()).trim(), isNotEmpty);

    final voice = container.read(speechOutputProvider);
    final time = Stopwatch()..start();
    final speaking = voice.speak('This is a long sentence. ' * 8);
    await Future<void>.delayed(const Duration(seconds: 2));
    await voice.stop();
    await speaking;
    debugPrint('cut off after ${time.elapsedMilliseconds} ms');
    expect(time.elapsedMilliseconds, lessThan(2600));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
