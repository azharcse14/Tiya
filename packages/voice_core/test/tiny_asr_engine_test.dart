import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_core/speech_engine/tinyasr_bindings.dart' as native;
import 'package:voice_core/voice_core.dart';

/// Plays a WAV file (16 kHz mono PCM16), then silence, faster than real time.
class WavMicrophone implements Microphone {
  WavMicrophone(this.path, {this.denied = false});
  final String path;
  final bool denied;
  bool _on = false;

  @override
  Future<Stream<Uint8List>> start() async {
    if (denied) throw const MicDenied();
    _on = true;
    return _play();
  }

  Stream<Uint8List> _play() async* {
    final wav = File(path).readAsBytesSync();
    for (var at = 44; _on; at += 3200) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      yield at + 3200 <= wav.length
          ? Uint8List.sublistView(wav, at, at + 3200)
          : Uint8List(3200);
    }
  }

  @override
  Future<void> stop() async => _on = false;
}

void main() {
  test('the built library has the expected API version', () {
    expect(native.version(), 10);
    expect(native.clock(), greaterThanOrEqualTo(0));
  });

  test('bad model files give an error, not a crash', () async {
    final engine = TinyAsrEngine(microphone: WavMicrophone(''));
    await expectLater(
      engine.load(modelPath: '/none', vadPath: '/none', language: 'en'),
      throwsStateError,
    );
    await expectLater(engine.listen(), emitsError(isStateError));
    await engine.dispose();
  });

  // TINYASR_FIXTURES: a folder with asr.tzf, vad.onnx and a.wav, in which
  // somebody says two sentences with two seconds between them.
  final fixtures = Platform.environment['TINYASR_FIXTURES'];
  group('with real models', skip: fixtures == null, () {
    Future<TinyAsrEngine> load(Microphone microphone) async {
      final engine = TinyAsrEngine(microphone: microphone);
      addTearDown(engine.dispose);
      await engine.load(
        modelPath: '$fixtures/asr.tzf',
        vadPath: '$fixtures/vad.onnx',
        language: 'en',
      );
      return engine;
    }

    test('live text, then words with rising times', () async {
      final engine = await load(WavMicrophone('$fixtures/a.wav'));
      for (var turn = 0; turn < 2; turn++) {
        final events = await engine.listen().toList();
        expect(events.whereType<SpeechPartial>(), isNotEmpty);
        final finals = events.whereType<SpeechFinal>();
        final words = [for (final f in finals) ...f.words];
        printOnFailure('${[for (final w in words) (w.word, w.start, w.end)]}');
        expect(words, isNotEmpty);
        for (var i = 1; i < words.length; i++) {
          expect(words[i].start, greaterThanOrEqualTo(words[i - 1].start));
        }
        // ignore: avoid_print
        print([for (final w in words) '${w.word}@${w.start.inMilliseconds}']);
      }
    });

    test('stop keeps what was heard, and denied is reported', () async {
      final engine = await load(WavMicrophone('$fixtures/a.wav'));
      final events = <SpeechEvent>[];
      final heard = Completer<void>();
      final done = engine.listen().listen((e) {
        events.add(e);
        if (!heard.isCompleted) heard.complete();
      }).asFuture<void>();
      await heard.future;
      await engine.stop();
      await done;
      expect(events.last, isA<SpeechFinal>());

      final denied = await load(WavMicrophone('', denied: true));
      await expectLater(denied.listen(), emitsError(isA<MicDenied>()));
    });
  });
}
