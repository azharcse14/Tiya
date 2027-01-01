import 'package:flutter_test/flutter_test.dart';
import 'package:tiya/features/feedback/metrics.dart';
import 'package:voice_core/voice_core.dart';

/// Words of [length] ms, one after the other; "~500" is a silence of 500 ms.
ChatTurn say(String script, {int length = 200}) {
  final words = <WordTiming>[];
  var at = 1000;
  for (final part in script.split(' ')) {
    if (part.startsWith('~')) {
      at += int.parse(part.substring(1));
      continue;
    }
    words.add(
      WordTiming(
        part,
        Duration(milliseconds: at),
        Duration(milliseconds: at += length),
      ),
    );
  }
  return ChatTurn(Speaker.user, words.map((w) => w.word).join(' '), words);
}

void main() {
  test('20 words over 10 s are 120 WPM', () {
    final turn = say(List.filled(20, 'word').join(' '), length: 500);
    expect(measure([turn]).wpm, 120);
  });

  test('WPM is weighted by time and leaves out short turns', () {
    final slow = say(List.filled(10, 'word').join(' '), length: 1000); // 60
    final fast = say(List.filled(10, 'word').join(' '), length: 250); // 240
    final short = say('yes I do', length: 50);
    expect(measure([slow, fast, short]).wpm, 96);
    expect(measure([short]).wpm, isNull);
  });

  test('only gaps over one second are long pauses, per turn', () {
    expect(measure([say('I ~1000 went ~1001 home ~3000 late')]).pauses, 2);
    expect(measure([say('one two'), say('three four')]).pauses, 0);
  });

  test('fillers', () {
    int fillers(String script) => measure([say(script)]).fillers;
    expect(fillers('Um, I worked, ah, in a bank, you know, and uh yes'), 4);
    expect(fillers('do you know the way'), 0);
    expect(fillers('you know the way'), 0);
    expect(fillers('I like tea'), 0);
    expect(fillers('it was like like very good'), 1);
    expect(fillers('it was ~400 like ~400 very good'), 1);
    expect(fillers('it was, like, very good'), 1);
  });

  test('typed turns and the character', () {
    final m = measure([
      const ChatTurn(Speaker.character, 'Hello there my friend.'),
      const ChatTurn(Speaker.user, "I'm here. I am HERE, um, now!"),
    ]);
    expect(m, (wpm: null, pauses: 0, fillers: 0, distinctWords: 4));
  });

  test('useful phrases match whole words', () {
    const phrases = ['I have experience in...', 'What do you recommend?'];
    expect(phrasesUsed(phrases, ['Yes. I have experience in sales']), 1);
    expect(phrasesUsed(phrases, ['I have experience inside', 'What do']), 0);
  });

  test('streak', () {
    final now = DateTime(2027, 3, 2, 9);
    DateTime day(int ago) => DateTime(2027, 3, 2 - ago, 23, 50);
    expect(streak([], now), 0);
    expect(streak([day(2), day(1), day(1), day(0)], now), 3);
    expect(streak([day(2), day(1)], now), 2);
    expect(streak([day(3), day(2)], now), 0);
    expect(streak([day(3), day(1), day(0)], now), 2);
  });
}
