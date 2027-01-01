import 'package:flutter_test/flutter_test.dart';
import 'package:tiya/features/shadowing/word_match.dart';

void main() {
  void check(String sentence, String heard, String missed) {
    final matched = matchWords(sentence, heard);
    final words = sentence.split(' ');
    expect(
      [
        for (final (i, word) in words.indexed)
          if (!matched[i]) word,
      ].join(' '),
      missed,
      reason: '"$heard"',
    );
  }

  test('marks the words that were not heard, in order', () {
    const s = 'I was responsible for a small team.';
    check(s, 'I was responsible for a small team', '');
    check(s, 'i was, responsible for small team!', 'a');
    check(s, 'um I was was responsible of a small team', 'for');
    check(s, 'team for a small', 'I was responsible team.');
    check(s, '', s);
  });

  test('contractions count as their full words', () {
    check('I am calling.', "I'm calling", '');
    check('It is going well, thanks.', 'It’s going well thanks', '');
    check('I do not have any allergies.', "I don't have any", 'allergies.');
  });
}
