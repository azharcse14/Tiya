import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiya/app/app.dart';

void main() {
  testWidgets('app boots to the first route', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TiyaApp()));
    await tester.pumpAndSettle();
    expect(find.text('টিয়া'), findsOneWidget);
  });
}
