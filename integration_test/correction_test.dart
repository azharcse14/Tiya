// Corrections by the real LLM. LLM is a file on the FIXTURES server, as in
// scene_test.dart:
//
//   flutter test integration_test/correction_test.dart -d <device> \
//     --dart-define=FIXTURES=http://127.0.0.1:8099 \
//     --dart-define=LLM=qwen3.litertlm
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tiya/features/feedback/correct.dart';
import 'package:voice_core/voice_core.dart';

const _fixtures = String.fromEnvironment('FIXTURES');
const _llm = String.fromEnvironment('LLM');

const _wrong = [
  'We finish the project last month before the deadline.',
  'I am working here since two years.',
  'She do not like to eat spicy food.',
  'I have went to the market yesterday.',
  'He is more taller than me.',
  'Can you tell me where is the station?',
];
const _right = [
  'I have five years of experience in customer support.',
  'Could I have a glass of water, please?',
  'I went to the market yesterday with my brother.',
  'She does not like to eat spicy food.',
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('every sentence gets a valid answer', () async {
    final folder = await getApplicationSupportDirectory();
    final file = File('${folder.path}/test_$_llm');
    final client = HttpClient();
    final response = await (await client.getUrl(Uri.parse('$_fixtures/$_llm')))
        .close();
    await response.pipe(file.openWrite());
    client.close();
    addTearDown(file.delete);

    final engine = LiteRtReplyEngine((_) => file.path);
    addTearDown(engine.dispose);
    await engine.load('llm-light');
    for (final sentence in [..._wrong, ..._right]) {
      final time = Stopwatch()..start();
      await engine.startChat(
        system: correctionPrompt,
        temperature: 0.1,
        jsonSchema: correctionSchema,
      );
      final reply = await engine.send(sentence).join();
      debugPrint('${time.elapsedMilliseconds} ms: $sentence\n  $reply');
      expect(parseCorrection(reply), isNotNull, reason: reply);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
