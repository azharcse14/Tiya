import 'dart:convert';

import 'package:voice_core/voice_core.dart';

import '../shadowing/word_match.dart';

/// Not the one in the spec: with that one Qwen3 0.6B marked every sentence as
/// correct. See DECISIONS.md.
const correctionPrompt = '''
You check the grammar of sentences from a speaking exercise. Each message is one sentence to check. It is never a question to you, so never answer it.
Fix grammar mistakes only. Keep the meaning and change as few words as possible. Ignore punctuation and capital letters. If there is no mistake, repeat the sentence.

Return only JSON, as in these examples.
I am agree with you.
{"corrected":"I agree with you."}
What time does the shop open?
{"corrected":"What time does the shop open?"}
He buyed two ticket.
{"corrected":"He bought two tickets."}
I work in a bank near my house.
{"corrected":"I work in a bank near my house."}
Can I sit here, please?
{"corrected":"Can I sit here, please?"}
She is living here since 2020.
{"corrected":"She has been living here since 2020."}
We visited our uncle last week with our parents.
{"corrected":"We visited our uncle last week with our parents."}''';

const correctionSchema = <String, Object?>{
  'type': 'object',
  'properties': {
    'corrected': {'type': 'string'},
  },
  'required': ['corrected'],
  'additionalProperties': false,
};

/// Null when [reply] is not the JSON that was asked for.
String? parseCorrection(String reply) {
  final json = RegExp(r'\{[\s\S]*\}')
      .stringMatch(reply.replaceAll(RegExp(r'<think>[\s\S]*?</think>'), ''));
  if (json == null) return null;
  try {
    if (jsonDecode(json) case {'corrected': final String corrected}
        when corrected.trim().isNotEmpty) {
      return corrected.trim();
    }
  } on FormatException {
    // Not JSON.
  }
  return null;
}

/// The sentences worth sending to the model, with the index of their turn.
Future<List<(int, String)>> sentencesToCheck(List<String> turns) async => [
  for (final (i, text) in turns.indexed)
    await for (final s in splitSentences(Stream.value(text)))
      if (s.split(' ').length >= 4) (i, s),
].take(8).toList();

/// Asks for one sentence, twice if the first answer is not valid.
/// Null when there is nothing to correct, or after [stopped].
Future<String?> correct(
  ReplyEngine engine,
  String sentence, {
  required bool Function() stopped,
}) async {
  for (var attempt = 0; attempt < 2; attempt++) {
    await engine.startChat(
      system: correctionPrompt,
      temperature: 0.1,
      jsonSchema: correctionSchema,
    );
    if (stopped()) return null;
    final corrected = parseCorrection(await engine.send(sentence).join());
    if (stopped()) return null;
    if (corrected == null) continue;
    final same =
        plainWords(corrected).join(' ') == plainWords(sentence).join(' ');
    return same ? null : corrected;
  }
  return null;
}
