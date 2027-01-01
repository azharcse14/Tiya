import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiya/app/app.dart';

import 'app_test.dart' show overrides;

void main() {
  setUp(rootBundle.clear);

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides(), child: const TiyaApp()),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  for (final brightness in Brightness.values) {
    testWidgets('labels, tap sizes and contrast, ${brightness.name}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await open(tester);
      Future<void> check(String screen) async {
        for (final rule in [
          androidTapTargetGuideline,
          iOSTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          await expectLater(tester, meetsGuideline(rule), reason: screen);
        }
      }

      await check('scenes');
      for (final screen in ['অগ্রগতি', 'সেটিংস']) {
        await tester.tap(find.byTooltip(screen));
        await tester.pumpAndSettle();
        await check(screen);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('চাকরির ইন্টারভিউ'));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await check('conversation');
      await tester.tap(find.byTooltip('লিখে উত্তর দিন'));
      await tester.pump(const Duration(seconds: 1));
      await check('typing');
      await tester.enterText(
        find.byType(TextField),
        'We finish the project before the deadline',
      );
      await tester.tap(find.byTooltip('পাঠান'));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('শেষ করুন'));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('আরও ভালো'), findsOneWidget);
      await check('feedback');
      semantics.dispose();
    });
  }

  testWidgets('with reduced motion nothing keeps moving', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await open(tester);
    await tester.tap(find.text('চাকরির ইন্টারভিউ'));
    await tester.pumpAndSettle(); // Would time out with a moving parrot.
    expect(find.textContaining('টিয়া বলছে'), findsOneWidget);
  });
}
