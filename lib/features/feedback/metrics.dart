import 'package:voice_core/voice_core.dart';

import '../shadowing/word_match.dart';

const _longPause = Duration(seconds: 1);

/// Enough to set a filler apart from the sentence around it.
const _shortPause = Duration(milliseconds: 300);

/// The recogniser drops most "um" and writes "uh" as "ah". See DECISIONS.md.
const _sounds = {'um', 'uh', 'ah', 'umm', 'uhh', 'uhm', 'hmm'};

typedef Metrics = ({int? wpm, int pauses, int fillers, int distinctWords});

/// Measures what the user said. Typed turns count only for [Metrics.distinctWords].
Metrics measure(List<ChatTurn> turns) {
  final mine = turns.where((t) => t.speaker == Speaker.user);
  var words = 0;
  var time = Duration.zero;
  var pauses = 0;
  var fillers = 0;
  for (final turn in mine) {
    final said = [
      for (final w in turn.words)
        if (plainWords(w.word).isNotEmpty) w,
    ];
    if (said.isEmpty) continue;
    if (said.length >= 5) {
      words += said.length;
      time += said.last.end - said.first.start;
    }
    for (var i = 1; i < said.length; i++) {
      if (said[i].start - said[i - 1].end > _longPause) pauses++;
    }
    fillers += _fillers(said);
  }
  return (
    wpm: time > Duration.zero
        ? (words * Duration.microsecondsPerMinute / time.inMicroseconds).round()
        : null,
    pauses: pauses,
    fillers: fillers,
    distinctWords: {
      for (final turn in mine)
        ...plainWords(turn.text).where((w) => !_sounds.contains(w)),
    }.length,
  );
}

int _fillers(List<WordTiming> said) {
  final plain = [for (final w in said) plainWords(w.word).join(' ')];
  final mark = RegExp(r'[,.!?;:]$');

  /// Whether the speaker broke off between word [i] - 1 and word [i].
  bool breakBefore(int i) =>
      i == 0 ||
      i == said.length ||
      mark.hasMatch(said[i - 1].word) ||
      said[i].start - said[i - 1].end >= _shortPause;

  var count = 0;
  for (var i = 0; i < said.length; i++) {
    final next = i + 1 < said.length ? plain[i + 1] : '';
    if (_sounds.contains(plain[i]) ||
        plain[i] == 'like' &&
            (next == 'like' || breakBefore(i) && breakBefore(i + 1)) ||
        plain[i] == 'you' &&
            next == 'know' &&
            breakBefore(i) &&
            breakBefore(i + 2)) {
      count++;
    }
  }
  return count;
}

/// How many of [phrases], such as "I have experience in...", were said.
int phrasesUsed(List<String> phrases, Iterable<String> said) {
  final texts = [for (final text in said) ' ${plainWords(text).join(' ')} '];
  return phrases
      .map((p) => ' ${plainWords(p).join(' ')} ')
      .where((p) => texts.any((t) => t.contains(p)))
      .length;
}

/// Days in a row with a session, up to today. A streak that ended yesterday
/// still counts: today is not over.
int streak(Iterable<DateTime> sessions, DateTime now) {
  final days = {for (final s in sessions) DateTime(s.year, s.month, s.day)};
  var day = DateTime(now.year, now.month, now.day);
  DateTime before(DateTime d) => DateTime(d.year, d.month, d.day - 1);
  if (!days.contains(day)) day = before(day);
  var count = 0;
  while (days.contains(day)) {
    count++;
    day = before(day);
  }
  return count;
}
