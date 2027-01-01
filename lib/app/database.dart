import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:voice_core/voice_core.dart';

part 'database.g.dart';

class Sessions extends Table {
  late final id = integer().autoIncrement()();
  late final sceneId = text()();
  late final startedAt = dateTime()();
  late final endedAt = dateTime()();

  /// Null when no turn was long enough to measure, or all were typed.
  late final wpm = integer().nullable()();
  late final pauses = integer()();
  late final fillers = integer()();
  late final distinctWords = integer()();
}

class Turns extends Table {
  late final id = integer().autoIncrement()();
  late final sessionId = integer().references(Sessions, #id)();
  late final role = textEnum<Speaker>()();
  late final text_ = text().named('text')();
}

class Corrections extends Table {
  late final id = integer().autoIncrement()();
  late final turnId = integer().references(Turns, #id)();
  late final original = text()();
  late final corrected = text()();
  late final saved = boolean().withDefault(const Constant(false))();
}

/// One row.
@DataClassName('SavedSettings')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';
  late final id = integer().withDefault(const Constant(0))();
  late final language = text()();
  late final captions = boolean()();
  late final voice = text()();
  late final speed = real()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Everything the app remembers, apart from the models. No audio.
@DriftDatabase(tables: [Sessions, Turns, Corrections, SettingsTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'tiya',
              native: const DriftNativeOptions(
                databaseDirectory: getApplicationSupportDirectory,
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Overwrite deleted conversations instead of only unlinking them.
      await customStatement('PRAGMA secure_delete = ON');
    },
  );

  /// Returns the id of the new session.
  Future<int> addSession(SessionsCompanion session, List<ChatTurn> said) =>
      transaction(() async {
        final id = await into(sessions).insert(session);
        await batch(
          (b) => b.insertAll(turns, [
            for (final turn in said)
              TurnsCompanion.insert(
                sessionId: id,
                role: turn.speaker,
                text_: turn.text,
              ),
          ]),
        );
        return id;
      });

  Future<Session> session(int id) =>
      (select(sessions)..where((s) => s.id.equals(id))).getSingle();

  /// What the user said, in order.
  Future<List<Turn>> userTurns(int sessionId) =>
      (select(turns)
            ..where(
              (t) =>
                  t.sessionId.equals(sessionId) &
                  t.role.equalsValue(Speaker.user),
            )
            ..orderBy([(t) => OrderingTerm(expression: t.id)]))
          .get();

  Stream<List<Session>> watchSessions() => (select(
    sessions,
  )..orderBy([(s) => OrderingTerm(expression: s.id)])).watch();

  Stream<List<Correction>> watchCorrections(int sessionId) {
    final ofSession = selectOnly(turns)
      ..addColumns([turns.id])
      ..where(turns.sessionId.equals(sessionId));
    return (select(corrections)
          ..where((c) => c.turnId.isInQuery(ofSession))
          ..orderBy([(c) => OrderingTerm(expression: c.id)]))
        .watch();
  }

  Stream<List<Correction>> watchPhrasebook() =>
      (select(corrections)
            ..where((c) => c.saved)
            ..orderBy([(c) => OrderingTerm(expression: c.id)]))
          .watch();

  Future<void> setSaved(Correction correction, bool saved) =>
      (update(corrections)..where((c) => c.id.equals(correction.id))).write(
        CorrectionsCompanion(saved: Value(saved)),
      );

  Future<void> deleteEverything() => transaction(() async {
    await delete(corrections).go();
    await delete(turns).go();
    await delete(sessions).go();
    await delete(settingsTable).go();
  });
}
