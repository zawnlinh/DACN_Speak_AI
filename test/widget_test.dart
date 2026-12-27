import 'package:flutter_test/flutter_test.dart';
import 'package:speak_ai/main.dart';

void main() {
  testWidgets('SpeakAI app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const SpeakAIApp());

    expect(find.byType(SpeakAIApp), findsOneWidget);
  });
}