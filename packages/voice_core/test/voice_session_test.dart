import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_core/fakes/fakes.dart';
import 'package:voice_core/voice_core.dart';

const _fast = Duration(milliseconds: 1);

class _Log {
  final events = <String>[];
}

class _LoggingSpeech extends FakeSpeechEngine {
  _LoggingSpeech(this.log, {super.lines, super.wordGap = _fast});
  final _Log log;
  @override
  Stream<SpeechEvent> listen() {
    log.events.add('listen');
    return super.listen();
  }
}

class _LoggingOutput extends FakeSpeechOutput {
  _LoggingOutput(this.log, {super.perCharacter = _fast});
  final _Log log;
  @override
  Future<void> stop() {
    log.events.add('tts stop');
    return super.stop();
  }
}

class _BrokenReply extends FakeReplyEngine {
  @override
  Stream<String> send(String userText) => Stream.error(StateError('x'));
}

class _Unloadable extends FakeReplyEngine {
  @override
  Future<void> startChat({
    required String system,
    double? temperature,
    int? topK,
    double? topP,
    Map<String, Object?>? jsonSchema,
  }) => Future.error(const ReplyLoadFailed());
  @override
  Stream<String> send(String userText) => Stream.error(const ReplyLoadFailed());
}

void main() {
  late _Log log;
  setUp(() => log = _Log());

  VoiceSession make({
    SpeechEngine? speech,
    ReplyEngine? reply,
    SpeechOutput? output,
    int maxTurns = 8,
  }) => VoiceSession(
    speech: speech ?? _LoggingSpeech(log),
    reply: reply ?? FakeReplyEngine(chunkGap: _fast),
    output: output ?? _LoggingOutput(log),
    system: '',
    opening: 'Hi.',
    closing: 'Bye.',
    maxTurns: maxTurns,
  );

  test('one turn goes through every state and back to idle', () async {
    final session = make();
    final states = <VoiceSessionState>[];
    session.addListener(() {
      if (states.lastOrNull != session.state) states.add(session.state);
    });
    await session.start();
    await session.tapMic();
    expect(states, [
      VoiceSessionState.speaking,
      VoiceSessionState.thinking, // Until the model has loaded.
      VoiceSessionState.idle,
      VoiceSessionState.listening,
      VoiceSessionState.thinking,
      VoiceSessionState.speaking,
      VoiceSessionState.idle,
    ]);
    expect(session.turns, hasLength(3));
    expect(session.turns[1].words, isNotEmpty);
  });

  test('mic tap while speaking stops TTS, then listens', () async {
    final session = make(
      speech: _LoggingSpeech(log, wordGap: const Duration(seconds: 9)),
      output: _LoggingOutput(log, perCharacter: const Duration(seconds: 9)),
    );
    unawaited(session.start());
    await pumpEventQueue();
    expect(session.state, VoiceSessionState.speaking);
    unawaited(session.tapMic());
    await pumpEventQueue();
    expect(log.events, ['tts stop', 'listen']);
    expect(session.state, VoiceSessionState.listening);
    await session.interrupt();
    expect(session.state, VoiceSessionState.idle);
  });

  test(
    'says the closing line after maxTurns and takes no more input',
    () async {
      final session = make(maxTurns: 2);
      await session.start();
      await session.tapMic();
      await session.tapMic();
      expect(session.finished, isTrue);
      expect(session.turns.last.text, 'Bye.');
      await session.tapMic();
      await session.sendText('more');
      expect(session.userTurns, 2);
    },
  );

  test('silence adds no turn', () async {
    final session = make(speech: _LoggingSpeech(log, lines: const ['']));
    await session.start();
    final listening = session.tapMic();
    await session.tapMic(); // Stop before any word.
    await listening;
    expect(session.heardNothing, isTrue);
    expect(session.userTurns, 0);
    expect(session.state, VoiceSessionState.idle);
  });

  test('a model that cannot start is reported, the mic stays usable', () async {
    final session = make(reply: _Unloadable());
    await session.start();
    expect(session.state, VoiceSessionState.error);
    expect(session.replyUnavailable, isTrue);
    await session.tapMic();
    expect(session.replyUnavailable, isTrue);
    expect(session.userTurns, 1);
  });

  test('sentences that were already said are left out', () async {
    final session = make(
      speech: _LoggingSpeech(log, lines: const ['I like to read books']),
      reply: FakeReplyEngine(
        chunkGap: _fast,
        replies: const [
          'I like to read books. That is great! Which book is the best?',
          'That is great! Which book is the best?',
          'Which book is the best?',
        ],
      ),
    );
    await session.start();
    final replies = <String>[];
    for (var i = 0; i < 3; i++) {
      await session.tapMic();
      replies.add(session.turns.last.text);
    }
    expect(replies, [
      'That is great! Which book is the best?',
      'That is great!',
      'Which book is the best?', // Better than no reply.
    ]);
  });

  test('a failing reply ends in error and can be retried', () async {
    final session = make(reply: _BrokenReply());
    await session.start();
    await session.sendText('hello');
    expect(session.state, VoiceSessionState.error);
    await session.tapMic();
    expect(session.userTurns, 2);
  });

  test('reasoning is neither shown nor spoken', () async {
    final output = FakeSpeechOutput(perCharacter: _fast);
    final session = make(
      output: output,
      reply: FakeReplyEngine(
        chunkGap: _fast,
        replies: const ['<think>secret plan. </think>Nice! Why?'],
      ),
    );
    await session.start();
    await session.sendText('hello');
    expect(session.turns.last.text, 'Nice! Why?');
    expect(output.spoken, ['Hi.', 'Nice!', 'Why?']);
  });

  test(
    'a call while speaking ends the turn, without the next sentence',
    () async {
      final output = FakeSpeechOutput(perCharacter: const Duration(seconds: 1));
      final session = make(
        output: output,
        reply: FakeReplyEngine(chunkGap: _fast),
      );
      unawaited(session.start());
      await pumpEventQueue();
      output.interrupt(); // During the opening.
      await pumpEventQueue();
      expect(session.state, VoiceSessionState.idle);

      unawaited(session.sendText('hello'));
      while (session.state != VoiceSessionState.speaking) {
        await Future<void>.delayed(_fast);
      }
      output.interrupt();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(session.state, VoiceSessionState.idle);
      expect(output.spoken, ['Hi.', 'That sounds great.']);
    },
  );

  test('disposing mid-speech is safe', () async {
    final session = make();
    unawaited(session.start());
    session.dispose();
    await pumpEventQueue();
  });
}
