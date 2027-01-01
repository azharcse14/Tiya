import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Scene {
  Scene.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      titleBn = json['titleBn'] as String,
      titleEn = json['titleEn'] as String,
      level = json['level'] as String,
      character = json['character'] as String,
      goal = json['goal'] as String,
      opening = json['opening'] as String,
      maxTurns = json['maxTurns'] as int,
      usefulPhrases = (json['usefulPhrases'] as List).cast<String>(),
      sentences = (json['sentences'] as List).cast<String>();

  final String id;
  final String titleBn;
  final String titleEn;
  final String level;
  final String character;
  final String goal;
  final String opening;
  final int maxTurns;
  final List<String> usefulPhrases;

  /// Complete sentences to read aloud in shadowing mode.
  final List<String> sentences;

  String title(String languageCode) => languageCode == 'bn' ? titleBn : titleEn;

  /// "Sarah, a friendly hiring manager" -> "Sarah".
  String get characterName => character.split(',').first;

  /// Longer than the one in the spec: with that one Qwen3 0.6B repeated the
  /// user's sentences as its own. See DECISIONS.md.
  String get systemPrompt =>
      '''
This is a role play. You are $character. The user is the other person, not you. Scene goal: $goal
The conversation has already started and you have greeted the user. Do not greet them or introduce yourself again.
For each message from the user, react to it in one short sentence, then ask one new question about it.
Talk to the user as "you". Never repeat or copy the user's sentence. Never answer your own question.
Use simple English at $level level. Stay in character. Do not correct the user's English.
No lists, emojis, or stage directions.''';
}

const closingLine =
    'It was great talking with you. Let us stop here for today. Goodbye!';

final scenesProvider = FutureProvider<List<Scene>>((_) async {
  final json = jsonDecode(await rootBundle.loadString('assets/scenes.json'));
  return [
    for (final scene in json as List)
      Scene.fromJson(scene as Map<String, dynamic>),
  ];
});
