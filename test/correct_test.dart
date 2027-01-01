import 'package:flutter_test/flutter_test.dart';
import 'package:tiya/features/feedback/correct.dart';
import 'package:voice_core/fakes/fakes.dart';

/// Answers each request with the next reply.
class _Scripted extends FakeReplyEngine {
  _Scripted(this.script);
  final List<String> script;
  int asked = 0;
  @override
  Stream<String> send(String userText) => Stream.value(script[asked++]);
}

void main() {
  test('parses JSON, also inside other text', () {
    const json = '{"corrected":" I went. "}';
    expect(parseCorrection(json), 'I went.');
    expect(parseCorrection('<think>{}</think>```json\n$json\n```'), 'I went.');
  });

  test('refuses everything else', () {
    for (final reply in [
      '',
      'I went.',
      '{"corrected":"I we',
      '{"corrected":true}',
      '{"corrected":" "}',
      '{"ok":false}',
      '[]',
    ]) {
      expect(parseCorrection(reply), isNull, reason: reply);
    }
  });

  test('sends at most 8 sentences of 4 words or more', () async {
    expect(
      await sentencesToCheck([
        'Yes. I like it here. No way!',
        'I am very sure',
      ]),
      [(0, 'I like it here.'), (1, 'I am very sure')],
    );
    expect(
      await sentencesToCheck(List.filled(9, 'This is a sentence')),
      hasLength(8),
    );
  });

  group('correct', () {
    Future<(String?, int)> ask(List<String> script) async {
      final engine = _Scripted(script);
      final result = await correct(
        engine,
        'I go home yesterday.',
        stopped: () => false,
      );
      return (result, engine.asked);
    }

    const good = '{"corrected":"I went home."}';

    test('retries once, then skips', () async {
      expect(await ask(['oops', good]), ('I went home.', 2));
      expect(await ask(['oops', 'oops', good]), (null, 2));
    });

    test('hides changes in punctuation and case only', () async {
      const same = '{"corrected":"i go home yesterday"}';
      expect(await ask([same]), (null, 1));
    });
  });
}
