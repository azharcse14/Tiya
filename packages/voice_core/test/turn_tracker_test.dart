import 'package:flutter_test/flutter_test.dart';
import 'package:voice_core/voice_core.dart';

String word(String text, double start, double end, [bool join = false]) =>
    '{"text":"$text","start":$start,"end":$end${join ? ',"join":true' : ''}}';

void main() {
  const s = Duration(seconds: 1);

  test('partial, then final words with times', () {
    final tracker = TurnTracker();
    final partial = tracker.add(
      '[{"type":"partial","open":[${word('I', .1, .2)}],"tail":[${word('am...', .2, .4)}]}]',
      s,
    );
    expect((partial.single as SpeechPartial).text, 'I am');
    final last = tracker.add(
      '[{"type":"commit","words":[${word('«I', .1, .2)},${word('am', .2, .4)},${word('.', .4, .5, true)},${word('»', .5, .5)}]}]',
      s * 2,
    );
    final done = last.single as SpeechFinal;
    expect(done.text, 'I am.');
    expect(done.words.last.start, const Duration(milliseconds: 200));
    expect(done.words.last.end, const Duration(milliseconds: 500));
  });

  test('silence without speech ends the turn', () {
    final tracker = TurnTracker()..add('[]', s);
    expect(tracker.isOver(s * 7.9), isFalse);
    expect(tracker.isOver(s * 8), isTrue);
  });

  test('a pause is longer inside a sentence than after one', () {
    final words = '[${word('I', .1, .2)}]';
    final tracker = TurnTracker()
      ..add('[{"type":"partial","open":$words,"tail":[]}]', s)
      ..add('[{"type":"eou","at":1,"p":0.2}]', s * 2);
    expect(tracker.isOver(s * 3.9), isFalse);
    expect(tracker.isOver(s * 4), isTrue);
    // Same words again with other punctuation is not new speech.
    tracker.add(
      '[{"type":"commit","words":[${word('I.', .1, .2)}]},{"type":"eou","at":1,"p":0.9}]',
      s * 2,
    );
    expect(tracker.isOver(s * 2.5), isTrue);
    expect(tracker.isOver(s * 2.4), isFalse);
  });
}
