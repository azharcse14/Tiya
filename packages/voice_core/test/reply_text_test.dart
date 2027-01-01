import 'package:flutter_test/flutter_test.dart';
import 'package:voice_core/voice_core.dart';

Future<List<String>> split(List<String> chunks) =>
    splitSentences(Stream.fromIterable(chunks)).toList();

void main() {
  test('splits streamed text into sentences in order', () async {
    expect(await split(['Hello there. How are', ' you?']), [
      'Hello there.',
      'How are you?',
    ]);
  });

  test('keeps abbreviations and decimals whole', () async {
    expect(await split(['Mr. Khan paid 3.', '5 dollars... Really? Yes']), [
      'Mr. Khan paid 3.5 dollars...',
      'Really?',
      'Yes',
    ]);
  });

  test('drops think blocks, even split across chunks or unclosed', () async {
    expect(await split(['<thi', 'nk>Hmm. Let me see. </th', 'ink>Hi! Ok?']), [
      'Hi!',
      'Ok?',
    ]);
    expect(await split(['Hi. ', '<think>never. ends. here']), ['Hi.']);
  });

  test('drops markdown and emojis but keeps digits', () {
    expect(
      cleanReply('## Hi **there** 😊👍🏽\n- see [this](http://x.y) 🇧🇩 at 10'),
      'Hi there see this at 10',
    );
  });
}
