import 'dart:convert';

import 'speech_engine.dart';

/// Turns the recogniser's JSON into [SpeechEvent]s and decides when the
/// speaker has finished. Time is the length of the audio pushed so far.
class TurnTracker {
  // Tuning knobs. Learners pause to search for words, so these are generous.
  static const nothingHeard = Duration(seconds: 8);
  static const midSentence = Duration(seconds: 3);
  static const afterSentence = Duration(milliseconds: 1500);

  final _final = StringBuffer();
  String _partial = '';
  String _heard = '';
  Duration _changed = Duration.zero;
  bool _sentenceEnded = false;

  bool isOver(Duration time) {
    final limit = _heard.isEmpty
        ? nothingHeard
        : _sentenceEnded
        ? afterSentence
        : midSentence;
    return time - _changed >= limit;
  }

  List<SpeechEvent> add(String json, Duration time) {
    final events = <SpeechEvent>[];
    var partial = _partial;
    bool? ended;
    for (final event in (jsonDecode(json) as List).cast<Map>()) {
      switch (event['type']) {
        case 'commit':
          final words = _words(event['words'] as List);
          if (words.isEmpty) continue;
          final text = _text(words);
          _final.write(text);
          events.add(SpeechFinal(text, words));
          partial = '';
        case 'partial':
          partial = _text(
            _words([...event['open'] as List, ...event['tail'] as List]),
          );
        case 'eou':
          ended = (event['p'] as num) > 0.5;
      }
    }
    if (partial != _partial) {
      _partial = partial;
      if (partial.isNotEmpty) events.add(SpeechPartial(partial));
    }
    // Punctuation and case change while the speaker is already silent.
    final heard = '$_final$partial'.toLowerCase().replaceAll(
      RegExp('[^a-z0-9]'),
      '',
    );
    if (heard != _heard) {
      _heard = heard;
      _changed = time;
      _sentenceEnded = false;
    }
    _sentenceEnded = ended ?? _sentenceEnded;
    return events;
  }

  static String _text(List<WordTiming> words) =>
      words.map((w) => w.word).join(' ');

  static List<WordTiming> _words(List<dynamic> json) {
    Duration time(Object? seconds) =>
        Duration(milliseconds: ((seconds! as num) * 1000).round());
    final words = <WordTiming>[];
    for (final word in json.cast<Map>()) {
      // Marks that the model adds by itself and nobody says.
      final text = (word['text'] as String)
          .replaceAll(RegExp(r'[«»…]|\.\.\.'), '')
          .trim();
      if (text.isEmpty) continue;
      final (start, end) = (time(word['start']), time(word['end']));
      if (word['join'] == true && words.isNotEmpty) {
        final last = words.removeLast();
        words.add(WordTiming(last.word + text, last.start, end));
      } else {
        words.add(WordTiming(text, start, end));
      }
    }
    return words;
  }
}
