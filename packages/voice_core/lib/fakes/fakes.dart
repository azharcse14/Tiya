/// Scripted engines: the app runs on these until the real ones land, and
/// tests keep using them.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../voice_core.dart';

class FakeSpeechEngine implements SpeechEngine {
  FakeSpeechEngine({
    this.lines = const [
      'I have experience in customer support',
      'I was responsible for a small team last year',
      'We finish the project before the deadline',
      'I like to learn new things every day',
    ],
    this.wordGap = const Duration(milliseconds: 250),
    this.denied = false,
  });

  final bool denied;

  final List<String> lines;
  final Duration wordGap;
  int _next = 0;
  void Function()? _finish;

  @override
  Future<void> load({
    required String modelPath,
    required String vadPath,
    required String language,
  }) async {}

  @override
  Stream<SpeechEvent> listen() {
    if (denied) return Stream.error(const MicDenied());
    final words = lines[_next++ % lines.length].split(' ');
    final out = StreamController<SpeechEvent>();
    var heard = 0;
    late final Timer timer;
    void finish() {
      _finish = null;
      timer.cancel();
      final said = words.take(heard).toList();
      out.add(
        SpeechFinal(said.join(' '), [
          for (final (i, word) in said.indexed)
            WordTiming(word, wordGap * i, wordGap * (i + 1)),
        ]),
      );
      out.close();
    }

    _finish = finish;
    timer = Timer.periodic(wordGap, (_) {
      if (heard == words.length) return finish();
      out.add(SpeechPartial(words.take(++heard).join(' ')));
    });
    return out.stream;
  }

  @override
  Future<void> stop() async => _finish?.call();

  @override
  Future<void> dispose() => stop();
}

class FakeReplyEngine implements ReplyEngine {
  FakeReplyEngine({
    this.replies = const [
      'That sounds great. What did you enjoy most about it?',
      'I see. Can you tell me about a difficult day?',
      'Good example. How did you solve the problem?',
      'Thank you for sharing. What would you like to do next?',
    ],
    this.corrections = const {
      'We finish the project before the deadline':
          'We finished the project before the deadline.',
    },
    this.chunkGap = const Duration(milliseconds: 60),
  });

  final List<String> replies;

  /// Answers of a chat with a JSON schema; other sentences are fine.
  final Map<String, String> corrections;
  bool _json = false;
  final Duration chunkGap;
  int _next = 0;
  bool _cancelled = false;

  @override
  Future<void> load(String modelId) async {}

  @override
  Future<void> startChat({
    required String system,
    double? temperature,
    int? topK,
    double? topP,
    Map<String, Object?>? jsonSchema,
  }) async {
    _next = 0;
    _json = jsonSchema != null;
  }

  @override
  Stream<String> send(String userText) async* {
    _cancelled = false;
    final reply = _json
        ? jsonEncode({'corrected': corrections[userText] ?? userText})
        : replies[_next++ % replies.length];
    await Future<void>.delayed(chunkGap * 12);
    for (final chunk in reply.split(RegExp(r'(?= )'))) {
      if (_cancelled) return;
      yield chunk;
      await Future<void>.delayed(chunkGap);
    }
  }

  @override
  Future<void> cancel() async => _cancelled = true;

  @override
  Future<void> dispose() => cancel();
}

class FakeSpeechOutput implements SpeechOutput {
  FakeSpeechOutput({this.perCharacter = const Duration(milliseconds: 50)});

  final Duration perCharacter;
  final List<String> spoken = [];
  final _interruptions = StreamController<void>.broadcast(sync: true);
  Timer? _timer;
  Completer<void>? _done;

  @override
  Stream<void> get interruptions => _interruptions.stream;

  /// A call comes in.
  void interrupt() {
    _interruptions.add(null);
    unawaited(stop());
  }

  @override
  Future<void> speak(String sentence) {
    spoken.add(sentence);
    final done = _done = Completer<void>();
    _timer = Timer(perCharacter * sentence.length, done.complete);
    return done.future;
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    if (_done case final done? when !done.isCompleted) done.complete();
  }
}

class FakeModelManager implements ModelManager {
  FakeModelManager({
    this.tick = const Duration(milliseconds: 150),
    Set<String> installed = const {},
  }) {
    for (final id in installed) {
      _states[id] = const Installed();
    }
  }

  final Duration tick;
  final _states = <String, ModelState>{};
  final _timers = <String, Timer>{};
  final _changes = StreamController<String>.broadcast();

  static ModelSpec _spec(
    String id,
    ModelKind kind,
    String title,
    int bytes,
    int ram,
  ) => ModelSpec(
    id: id,
    kind: kind,
    title: title,
    url: Uri.parse('https://example.invalid/$id'),
    sizeBytes: bytes,
    sha256: '',
    minRamGB: ram,
    license: 'Apache-2.0',
  );

  @override
  final List<ModelSpec> catalog = [
    _spec('asr-en', ModelKind.asr, 'English voice', 33400935, 3),
    _spec('vad', ModelKind.vad, 'Voice detector', 1936861, 3),
    _spec('llm-light', ModelKind.llm, 'Qwen3 0.6B', 613722264, 4),
    _spec('llm-mid', ModelKind.llm, 'Qwen2.5 1.5B', 1597922856, 6),
    _spec('llm-best', ModelKind.llm, 'Gemma 4 E2B', 2588147712, 8),
  ];

  void _set(String id, ModelState state) {
    _states[id] = state;
    _changes.add(id);
  }

  ModelState _get(String id) => _states[id] ?? const NotInstalled();

  @override
  Stream<ModelState> watch(String id) => Stream.multi((out) {
    out.add(_get(id));
    final sub = _changes.stream
        .where((changed) => changed == id)
        .listen((_) => out.add(_get(id)));
    out.onCancel = sub.cancel;
  });

  @override
  Future<ModelSpec?> recommend() async =>
      catalog.firstWhere((m) => m.id == 'llm-mid');

  @override
  Future<void> download(String id, {bool wifiOnly = true}) async {
    final total = catalog.firstWhere((m) => m.id == id).sizeBytes;
    var step = 0;
    _timers[id]?.cancel();
    _set(id, Downloading(0, total));
    _timers[id] = Timer.periodic(tick, (timer) {
      step++;
      if (step <= 20) return _set(id, Downloading(total * step ~/ 20, total));
      if (step == 21) return _set(id, const Verifying());
      timer.cancel();
      _set(id, const Installed());
    });
  }

  @override
  File fileOf(ModelSpec model) => File(model.id);

  @override
  Future<void> cancel(String id) => delete(id);

  @override
  Future<void> delete(String id) async {
    _timers.remove(id)?.cancel();
    _set(id, const NotInstalled());
  }

  @override
  Future<void> importFile(String id, String path) async =>
      _set(id, const Installed());
}
