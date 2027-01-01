final _think = RegExp(r'<think>[\s\S]*?(</think>|$)');
final _closedThink = RegExp(r'<think>[\s\S]*?</think>');
final _emoji = RegExp(
  // The lint does not know these Unicode properties; reply_text_test covers them.
  // ignore: valid_regexps
  r'[\p{Extended_Pictographic}\p{Emoji_Modifier}\p{Regional_Indicator}\u200d\ufe0f]',
  unicode: true,
);
final _link = RegExp(r'\[([^\]]*)\]\([^)]*\)');
final _lineMarker = RegExp(r'^\s*(#+|[-*+]|\d+\.)\s+', multiLine: true);

/// Sentence end followed by whitespace, so "3.5" and a half-streamed "..." stay whole.
final _sentenceEnd = RegExp(r'''[.!?]+["')\]]*(?=\s)''');
final _abbreviation = RegExp(r'\b(Mr|Mrs|Ms|Dr|St|vs|e\.g|i\.e)\.$');

/// Removes reasoning, markdown and emojis from model output.
String cleanReply(String text) => text
    .replaceAll(_think, '')
    .replaceAllMapped(_link, (m) => m[1]!)
    .replaceAll(_lineMarker, '')
    .replaceAll(RegExp(r'[*_`~]'), '')
    .replaceAll(_emoji, '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Turns streamed model text into clean sentences, each emitted once complete.
Stream<String> splitSentences(Stream<String> chunks) async* {
  var buffer = '';
  await for (final chunk in chunks) {
    buffer = (buffer + chunk).replaceAll(_closedThink, '');
    var from = 0;
    while (true) {
      final matches = _sentenceEnd.allMatches(buffer, from);
      if (matches.isEmpty) break;
      final end = matches.first.end;
      final open = buffer.indexOf('<think>');
      if (open >= 0 && open < end) break; // Still reasoning.
      final raw = buffer.substring(0, end);
      if (_abbreviation.hasMatch(raw)) {
        from = end;
        continue;
      }
      buffer = buffer.substring(end);
      from = 0;
      final sentence = cleanReply(raw);
      if (sentence.isNotEmpty) yield sentence;
    }
  }
  final rest = cleanReply(buffer);
  if (rest.isNotEmpty) yield rest;
}
