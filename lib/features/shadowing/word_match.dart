import 'dart:math';

const _endings = {
  "n't": ' not',
  "'m": ' am',
  "'re": ' are',
  "'ve": ' have',
  "'ll": ' will',
  "'d": ' would',
  "'s": ' is',
};

/// Lower-case words without punctuation, contractions written out.
List<String> plainWords(String text) {
  var out = text.toLowerCase().replaceAll('’', "'");
  out = out.replaceAll("can't", 'can not').replaceAll("won't", 'will not');
  _endings.forEach((short, long) => out = out.replaceAll(short, long));
  return out
      .replaceAll(RegExp('[^a-z0-9 ]'), ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .toList();
}

/// For each space-separated word of [sentence], whether [heard] has it in the
/// same order. Case, punctuation and contractions do not matter.
List<bool> matchWords(String sentence, String heard) {
  final shown = sentence.split(' ');
  final expected = [
    for (final (i, word) in shown.indexed)
      for (final part in plainWords(word)) (i, part),
  ];
  final said = plainWords(heard);
  // Longest common subsequence of the two word lists.
  final best = [
    for (var i = 0; i <= expected.length; i++) List.filled(said.length + 1, 0),
  ];
  for (var i = expected.length - 1; i >= 0; i--) {
    for (var j = said.length - 1; j >= 0; j--) {
      best[i][j] = expected[i].$2 == said[j]
          ? best[i + 1][j + 1] + 1
          : max(best[i + 1][j], best[i][j + 1]);
    }
  }
  final matched = List.filled(shown.length, true);
  for (var i = 0, j = 0; i < expected.length; i++) {
    while (j < said.length && best[i][j] == best[i][j + 1]) {
      j++;
    }
    if (j < said.length &&
        expected[i].$2 == said[j] &&
        best[i][j] == best[i + 1][j + 1] + 1) {
      j++;
    } else {
      matched[expected[i].$1] = false;
    }
  }
  return matched;
}
