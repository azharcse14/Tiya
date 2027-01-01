import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiya/app/database.dart';
import 'package:tiya/app/providers.dart';
import 'package:voice_core/voice_core.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> addSession() => db.addSession(
    SessionsCompanion.insert(
      sceneId: 'restaurant',
      startedAt: DateTime(2027),
      endedAt: DateTime(2027),
      pauses: 1,
      fillers: 2,
      distinctWords: 3,
    ),
    const [ChatTurn(Speaker.character, 'Hi'), ChatTurn(Speaker.user, 'Hello')],
  );

  Future<void> correctFirstTurn(int session) async {
    final turn = (await db.userTurns(session)).single;
    await db
        .into(db.corrections)
        .insert(
          CorrectionsCompanion.insert(
            turnId: turn.id,
            original: 'Hello',
            corrected: 'Hello!',
          ),
        );
  }

  test(
    'corrections belong to a session; saved ones to the phrasebook',
    () async {
      final (first, second) = (await addSession(), await addSession());
      await correctFirstTurn(first);
      expect(await db.watchCorrections(second).first, isEmpty);
      final correction = (await db.watchCorrections(first).first).single;
      expect(await db.watchPhrasebook().first, isEmpty);
      await db.setSaved(correction, true);
      expect(await db.watchPhrasebook().first, hasLength(1));
    },
  );

  test('settings survive', () async {
    expect((await Settings.read(db)).voice, 'US');
    const changed = Settings(
      locale: Locale('en'),
      captions: false,
      voice: 'UK',
      speed: 0.7,
    );
    await const Settings().write(db);
    await changed.write(db);
    final read = await Settings.read(db);
    expect(
      (read.locale, read.captions, read.voice, read.speed),
      (const Locale('en'), false, 'UK', 0.7),
    );
  });

  test('deleteEverything leaves every table empty', () async {
    await correctFirstTurn(await addSession());
    await const Settings().write(db);
    for (final table in db.allTables) {
      expect(await db.select(table).get(), isNotEmpty);
    }
    await db.deleteEverything();
    for (final table in db.allTables) {
      expect(await db.select(table).get(), isEmpty);
    }
  });
}
