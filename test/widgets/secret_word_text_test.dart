import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:who_knows/widgets/secret_word_text.dart';

void main() {
  group('SecretWordText', () {
    testWidgets('renders single long word on one line inside narrow container',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: SecretWordText(
                  text: 'Cryptocurrency',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('CRYPTOCURRENCY'), findsOneWidget);
      expect(find.byType(FittedBox), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders multi-word phrase with one FittedBox per word inside Wrap',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: SecretWordText(
                  text: 'Solar Panel',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('SOLAR'), findsOneWidget);
      expect(find.text('PANEL'), findsOneWidget);
      expect(find.byType(Wrap), findsOneWidget);
      expect(find.byType(FittedBox), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('falls back to ??? when empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SecretWordText(
              text: '   ',
              style: TextStyle(fontSize: 40),
            ),
          ),
        ),
      );

      expect(find.text('???'), findsOneWidget);
    });
  });
}
