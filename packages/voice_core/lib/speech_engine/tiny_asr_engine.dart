import 'dart:async';
import 'dart:collection';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import 'microphone.dart';
import 'speech_engine.dart';
import 'tinyasr_bindings.dart' as native;
import 'turn_tracker.dart';

/// [SpeechEngine] on TinyASR. Recognition runs in an isolate of its own.
class TinyAsrEngine implements SpeechEngine {
  TinyAsrEngine({Microphone? microphone})
    : _microphone = microphone ?? DeviceMicrophone();

  final Microphone _microphone;
  Future<_Worker>? _worker;
  Future<void> _turn = Future.value();
  void Function()? _endTurn;

  @override
  Future<void> load({
    required String modelPath,
    required String vadPath,
    required String language,
  }) async {
    await dispose();
    await (_worker = _Worker.spawn((modelPath, vadPath, language)));
  }

  @override
  Stream<SpeechEvent> listen() {
    final out = StreamController<SpeechEvent>();
    final ended = Completer<void>();
    void end() => ended.isCompleted ? null : ended.complete();
    final previous = _turn;
    _endTurn?.call();
    _endTurn = end;
    out.onCancel = end;
    _turn = () async {
      await previous;
      try {
        await _listen(out.add, ended);
      } on Object catch (e, trace) {
        out.addError(e, trace);
      }
      unawaited(out.close());
    }();
    return out.stream;
  }

  Future<void> _listen(
    void Function(SpeechEvent) emit,
    Completer<void> ended,
  ) async {
    final worker = await (_worker ?? (throw StateError('not loaded')));
    if (ended.isCompleted) return;
    final tracker = TurnTracker();
    final busy = Stopwatch();
    var pushed = Duration.zero;
    void end() => ended.isCompleted ? null : ended.complete();

    await worker.ask(_Request.start);
    StreamSubscription<Uint8List>? audio;
    final answers = <Future<void>>[];
    try {
      audio = (await _microphone.start()).listen(
        (chunk) {
          answers.add(() async {
            final json = await worker.ask(chunk);
            pushed += Duration(microseconds: chunk.length * 1000000 ~/ 32000);
            tracker.add(json, pushed).forEach(emit);
            if (tracker.isOver(pushed)) end();
          }());
        },
        onDone: end,
        onError: (Object _) => end(),
      );
      busy.start();
      await ended.future;
    } finally {
      await audio?.cancel();
      await _microphone.stop();
      await Future.wait(answers);
      final json = await worker.ask(_Request.finish);
      tracker.add(json, pushed).forEach(emit);
    }
    // Numbers only, never the text.
    if (kDebugMode) {
      debugPrint(
        'TinyAsrEngine: ${pushed.inMilliseconds} ms of audio, done after '
        '${busy.elapsedMilliseconds} ms',
      );
    }
  }

  @override
  Future<void> stop() async {
    _endTurn?.call();
    await _turn;
  }

  @override
  Future<void> dispose() async {
    await stop();
    final worker = _worker;
    _worker = null;
    try {
      await (await worker)?.ask(_Request.close);
    } on Object {
      // It never loaded.
    }
  }
}

enum _Request { start, finish, close }

/// Owns the native objects. Answers requests one by one, in order.
class _Worker {
  _Worker._(this._requests, this._answers, this._waiting);
  final SendPort _requests;
  final ReceivePort _answers;
  final Queue<Completer<String>> _waiting;

  static Future<_Worker> spawn((String, String, String) files) async {
    final answers = ReceivePort();
    final waiting = Queue<Completer<String>>();
    final ready = Completer<_Worker>();
    answers.listen((message) {
      switch (message) {
        case final SendPort requests:
          ready.complete(_Worker._(requests, answers, waiting));
        case final String json:
          waiting.removeFirst().complete(json);
        default: // [error, stack trace] of the isolate, which is now gone.
          final error = StateError('speech: ${(message as List).first}');
          answers.close();
          if (!ready.isCompleted) ready.completeError(error);
          while (waiting.isNotEmpty) {
            waiting.removeFirst().completeError(error);
          }
      }
    });
    await Isolate.spawn(
      _main,
      (answers.sendPort, files),
      onError: answers.sendPort,
      debugName: 'speech',
    );
    return ready.future;
  }

  /// [request] is a [_Request] or PCM16 bytes.
  Future<String> ask(Object request) async {
    final answer = Completer<String>();
    _waiting.add(answer);
    _requests.send(request);
    final json = await answer.future;
    if (request == _Request.close) _answers.close();
    return json;
  }

  static void _main((SendPort, (String, String, String)) setup) {
    final (answers, (model, vad, language)) = setup;
    const errorLength = 512;
    final error = calloc<Uint8>(errorLength).cast<Utf8>();
    final models = using(
      (arena) => native.loadFile(
        model.toNativeUtf8(allocator: arena),
        vad.toNativeUtf8(allocator: arena),
        error,
        errorLength,
      ),
    );
    if (models == nullptr) throw StateError(error.toDartString());
    Pointer<native.Session> session = nullptr;
    final requests = ReceivePort();

    String answer(Object? request) {
      switch (request) {
        case _Request.start:
          native.freeSession(session);
          session = using(
            (arena) => native.newSession(
              models,
              language.toNativeUtf8(allocator: arena),
              Native.addressOf(native.clock),
              0,
              0,
              error,
              errorLength,
            ),
          );
          if (session == nullptr) throw StateError(error.toDartString());
        case final Uint8List pcm:
          final samples = ByteData.sublistView(pcm);
          final length = pcm.length ~/ 2;
          return using((arena) {
            final buffer = arena<Float>(length);
            for (var i = 0; i < length; i++) {
              buffer[i] = samples.getInt16(i * 2, Endian.little) / 32768;
            }
            return native.push(session, buffer, length).toDartString();
          });
        case _Request.finish:
          final json = native.finish(session).toDartString();
          native.freeSession(session);
          session = nullptr;
          return json;
        case _Request.close:
          native.freeSession(session);
          native.freeModels(models);
          calloc.free(error);
          requests.close();
      }
      return '[]';
    }

    requests.listen((request) => answers.send(answer(request)));
    answers.send(requests.sendPort);
  }
}
