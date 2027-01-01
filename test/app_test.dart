import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiya/app/app.dart';
import 'package:tiya/app/database.dart';
import 'package:tiya/app/providers.dart';
import 'package:voice_core/fakes/fakes.dart';
import 'package:voice_core/voice_core.dart';

class _BrokenReply extends FakeReplyEngine {
  @override
  Stream<String> send(String userText) => Stream.error(StateError('x'));
}

/// Works until [fixed], then answers.
class _BrokenReview extends FakeReplyEngine {
  bool fixed = false;
  bool _review = false;
  @override
  Future<void> startChat({
    required String system,
    double? temperature,
    int? topK,
    double? topP,
    Map<String, Object?>? jsonSchema,
  }) {
    _review = jsonSchema != null;
    return super.startChat(system: system, jsonSchema: jsonSchema);
  }

  @override
  Stream<String> send(String userText) =>
      _review && !fixed ? Stream.error(StateError('x')) : super.send(userText);
}

final _fakes = [
  databaseProvider.overrideWith((ref) {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    ref.onDispose(db.close);
    return db;
  }),
  speechOutputProvider.overrideWith((_) => FakeSpeechOutput()),
  deviceInfoProvider.overrideWith(
    (_) async => (ramGB: 6, freeBytes: 42000000000),
  ),
];

/// The whole app on fakes, set up.
List<Override> overrides({
  ReplyEngine? reply,
  SpeechEngine? speech,
  Set<String> installed = const {'asr-en', 'vad', 'llm-light'},
}) => [
  ..._fakes,
  speechEngineProvider.overrideWithValue(speech ?? FakeSpeechEngine()),
  startsSetUpProvider.overrideWithValue(true),
  modelManagerProvider.overrideWith(
    (_) => FakeModelManager(installed: installed),
  ),
  replyEngineProvider.overrideWithValue(reply ?? FakeReplyEngine()),
];

const _mic = 'কথা বলা শুরু করুন';
const _idle = 'মাইকে চাপ দিয়ে কথা বলুন';

void main() {
  // A cached asset future belongs to the previous test's fake clock.
  setUp(rootBundle.clear);

  Future<void> openApp(
    WidgetTester tester, {
    ReplyEngine? reply,
    SpeechEngine? speech,
    Set<String> installed = const {'asr-en', 'vad', 'llm-light'},
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(
          reply: reply,
          speech: speech,
          installed: installed,
        ),
        child: const TiyaApp(),
      ),
    );
    // The parrot never settles, so time is pumped by hand.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 600 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  Future<void> openScene(WidgetTester tester) async {
    await tester.tap(find.text('চাকরির ইন্টারভিউ'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('conversation shows every state', (tester) async {
    await openApp(tester);
    await openScene(tester);
    expect(find.textContaining('টিয়া বলছে'), findsOneWidget);
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.byTooltip(_mic));
    await waitFor(tester, find.textContaining('শুনছি'));
    await waitFor(tester, find.text('টিয়া ভাবছে'));
    await waitFor(tester, find.textContaining('টিয়া বলছে'));
    await waitFor(tester, find.text(_idle));
  });

  testWidgets('a failed reply shows the error state', (tester) async {
    await openApp(tester, reply: _BrokenReply());
    await openScene(tester);
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.byTooltip(_mic));
    await waitFor(tester, find.textContaining('সমস্যা হয়েছে'));
  });

  testWidgets('a complete scene plays through to feedback', (tester) async {
    await openApp(tester);
    await openScene(tester);
    for (var turn = 0; turn < 8; turn++) {
      await waitFor(tester, find.text(_idle));
      await tester.tap(find.byTooltip(_mic));
      await tester.pump();
    }
    await waitFor(tester, find.text('ফিডব্যাক দেখুন'));
    await tester.tap(find.text('ফিডব্যাক দেখুন'));
    await waitFor(tester, find.text('AI-এর পরামর্শ, ভুল হতে পারে'));
    expect(find.text('২৪০'), findsOneWidget); // 250 ms per word.
    expect(find.text('২/৩'), findsOneWidget);

    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(seconds: 1)); // All 8 sentences.
    }
    expect(find.textContaining('টিয়া আপনার বাক্যগুলো দেখছে'), findsNothing);
    await tester.scrollUntilVisible(
      find.byTooltip('ফ্রেজবুকে রাখুন').first,
      100,
    );
    await tester.tap(find.byTooltip('ফ্রেজবুকে রাখুন').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('ফ্রেজবুক থেকে সরান'), findsOneWidget);

    // Progress shows it, until the data is deleted.
    await tester.scrollUntilVisible(find.text('অন্য দৃশ্য বেছে নিন'), 100);
    await tester.tap(find.text('অন্য দৃশ্য বেছে নিন'));
    await tester.pumpAndSettle();
    const corrected = 'We finished the project before the deadline.';
    await tester.tap(find.byTooltip('অগ্রগতি'));
    await tester.pumpAndSettle();
    expect(find.text('২৪০'), findsOneWidget);
    expect(find.text('১'), findsOneWidget); // Streak.
    expect(find.text(corrected), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('সেটিংস'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('আমার তথ্য মুছুন'), 200);
    await tester.ensureVisible(find.text('আমার তথ্য মুছুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('আমার তথ্য মুছুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('মুছুন').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('অগ্রগতি'));
    await tester.pumpAndSettle();
    expect(find.text('০'), findsOneWidget);
    expect(find.text(corrected), findsNothing);
  });

  /// One spoken turn, then the feedback screen.
  Future<void> openFeedback(WidgetTester tester) async {
    await openScene(tester);
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.byTooltip(_mic));
    await waitFor(tester, find.textContaining('শুনছি'));
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.text('শেষ করুন'));
    await waitFor(tester, find.text('AI-এর পরামর্শ, ভুল হতে পারে'));
    await tester.pump(const Duration(seconds: 1)); // The old screen leaves.
  }

  testWidgets('a failed review can be retried', (tester) async {
    final reply = _BrokenReview();
    await openApp(tester, reply: reply);
    await openFeedback(tester);
    await waitFor(tester, find.text('বাক্যগুলো দেখা যায়নি'));
    reply.fixed = true;
    await tester.scrollUntilVisible(find.text('আবার চেষ্টা করুন'), 100);
    await tester.tap(find.text('আবার চেষ্টা করুন'));
    await waitFor(tester, find.text('এবার কোনো পরামর্শ নেই'));
  });

  testWidgets('practising again during the review starts a clean scene', (
    tester,
  ) async {
    await openApp(tester);
    await openFeedback(tester);
    await tester.scrollUntilVisible(find.text('আবার অনুশীলন করুন'), 100);
    await tester.tap(find.text('আবার অনুশীলন করুন'));
    await tester.pump(const Duration(seconds: 1));
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.byTooltip(_mic));
    await waitFor(tester, find.textContaining('What did you enjoy'));
  });

  testWidgets('leaving mid-speech is clean', (tester) async {
    await openApp(tester);
    await openScene(tester);
    await tester.tap(find.text('শেষ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('একটি দৃশ্য বেছে নিন'), findsOneWidget);
  });

  testWidgets('without the mic the user can type', (tester) async {
    await openApp(tester, speech: FakeSpeechEngine(denied: true));
    await openScene(tester);
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.byTooltip(_mic));
    await waitFor(tester, find.textContaining('অনুমতি নেই'));
    await tester.enterText(find.byType(TextField), 'Hello there');
    await tester.tap(find.byTooltip('পাঠান'));
    await waitFor(tester, find.text('Hello there'));
    await waitFor(tester, find.text(_idle));
  });

  testWidgets('without an LLM, scenes open shadowing mode', (tester) async {
    await openApp(
      tester,
      installed: {'asr-en', 'vad'},
      speech: FakeSpeechEngine(
        lines: ['I have five years experience in customer support'],
      ),
    );
    expect(find.textContaining('বাক্য পড়ে বলার চর্চা'), findsOneWidget);
    await openScene(tester);
    await tester.tap(find.byTooltip(_mic));
    await waitFor(tester, find.textContaining('৯টির মধ্যে ৮টি'));
    expect(find.textContaining('আবার বলুন: of'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('পরেরটি'));
      await tester.pump();
    }
    await tester.tap(find.text('শেষ'));
    await tester.pumpAndSettle();
    expect(find.text('একটি দৃশ্য বেছে নিন'), findsOneWidget);
  });

  testWidgets('without any model, scenes lead to setup', (tester) async {
    await openApp(tester, installed: {});
    await openScene(tester);
    expect(find.text('এখন নয়'), findsOneWidget);
  });

  testWidgets('a model downloads after the user agrees', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._fakes,
          speechEngineProvider.overrideWithValue(FakeSpeechEngine()),
          modelManagerProvider.overrideWith((_) => FakeModelManager()),
        ],
        child: const TiyaApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('ডাউনলোড').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Apache-2.0'), findsOneWidget);
    await tester.tap(find.text('ডাউনলোড').last);
    await waitFor(tester, find.textContaining('ডাউনলোড হচ্ছে'));
    await waitFor(tester, find.text('প্রস্তুত'));
  });

  testWidgets('small phone, double text size: nothing overflows', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openApp(tester);
    await openScene(tester);
    await waitFor(tester, find.text(_idle));
    await tester.tap(find.byTooltip('লিখে উত্তর দিন'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('শেষ করুন'));
    await tester.pumpAndSettle();
    for (final screen in ['অগ্রগতি', 'সেটিংস']) {
      await tester.tap(find.byTooltip(screen));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });
}
