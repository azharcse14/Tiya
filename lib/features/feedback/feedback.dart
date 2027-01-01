import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voice_core/voice_core.dart';

import '../../app/database.dart';
import '../../app/providers.dart';
import '../scenes/scene.dart';
import 'correct.dart';
import 'metrics.dart';

typedef SessionFeedback = ({Session session, int phrasesUsed, int phrases});

final feedbackProvider = FutureProvider.autoDispose
    .family<SessionFeedback, int>((ref, id) async {
      final db = ref.watch(databaseProvider);
      final session = await db.session(id);
      final said = await db.userTurns(id);
      final scenes = await ref.watch(scenesProvider.future);
      final phrases = scenes
          .firstWhere((s) => s.id == session.sceneId)
          .usefulPhrases;
      return (
        session: session,
        phrasesUsed: phrasesUsed(phrases, said.map((t) => t.text_)),
        phrases: phrases.length,
      );
    });

final correctionsProvider = StreamProvider.autoDispose
    .family<List<Correction>, int>(
      (ref, id) => ref.watch(databaseProvider).watchCorrections(id),
    );

final phrasebookProvider = StreamProvider.autoDispose<List<Correction>>(
  (ref) => ref.watch(databaseProvider).watchPhrasebook(),
);

/// Oldest first.
final sessionsProvider = StreamProvider.autoDispose<List<Session>>(
  (ref) => ref.watch(databaseProvider).watchSessions(),
);

enum ReviewState { running, done, failed }

/// Lets the model check the sentences of one session, one by one. Pauses
/// while the app is hidden.
class Reviewer extends Notifier<ReviewState> {
  Reviewer(this.sessionId);
  final int sessionId;

  late AppDatabase _db;
  late ReplyEngine _engine;

  /// Not checked yet, with the id of their turn. Null before the first run.
  List<(int, String)>? _left;
  bool _stopped = false;
  Future<void>? _running;

  @override
  ReviewState build() {
    _db = ref.watch(databaseProvider);
    _engine = ref.watch(replyEngineProvider);
    final lifecycle = AppLifecycleListener(onHide: stop, onShow: start);
    ref.onDispose(lifecycle.dispose);
    ref.onDispose(stop);
    Future.microtask(start);
    return ReviewState.running;
  }

  /// Starts, or goes on after [stop] or a failure.
  Future<void> start() async {
    _stopped = false;
    await _running;
    if (_stopped || !ref.mounted) return;
    await (_running ??= _run().whenComplete(() => _running = null));
  }

  /// Call before the engine is used for something else.
  void stop() {
    if (_stopped) return;
    _stopped = true;
    if (_running != null) _engine.cancel().ignore();
  }

  Future<void> _run() async {
    state = ReviewState.running;
    try {
      final left = _left ??= await _sentences();
      while (left.isNotEmpty && !_stopped) {
        final (turn, sentence) = left.first;
        final corrected = await correct(
          _engine,
          sentence,
          stopped: () => _stopped,
        );
        if (_stopped) return;
        if (corrected != null) {
          await _db
              .into(_db.corrections)
              .insert(
                CorrectionsCompanion.insert(
                  turnId: turn,
                  original: sentence,
                  corrected: corrected,
                ),
              );
        }
        left.removeAt(0);
      }
      if (!_stopped) state = ReviewState.done;
    } on Object catch (e) {
      // The type only: messages could contain conversation text.
      debugPrint('Reviewer: ${e.runtimeType}');
      if (!_stopped) state = ReviewState.failed;
    }
  }

  Future<List<(int, String)>> _sentences() async {
    final turns = await _db.userTurns(sessionId);
    return [
      for (final (i, sentence) in await sentencesToCheck([
        for (final turn in turns) turn.text_,
      ]))
        (turns[i].id, sentence),
    ];
  }
}

final reviewerProvider = NotifierProvider.autoDispose
    .family<Reviewer, ReviewState, int>(Reviewer.new);
