import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:who_knows/widgets/reveal_gesture.dart';

void main() {
  group('RevealGesture full-screen curtain', () {
    testWidgets('slides full-screen cover upward on drag past threshold',
        (tester) async {
      var revealed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 800,
              child: RevealGesture(
                onRevealed: () => revealed = true,
                coverContent: const Center(child: Text('COVER')),
                hiddenContent: const Center(child: Text('SECRET WORD')),
              ),
            ),
          ),
        ),
      );

      expect(find.text('COVER'), findsOneWidget);
      expect(revealed, isFalse);

      await tester.drag(find.text('COVER'), const Offset(0, -350));
      await tester.pumpAndSettle();

      expect(revealed, isTrue);
      expect(find.text('COVER'), findsNothing);
      expect(find.text('SECRET WORD'), findsOneWidget);
    });

    testWidgets('snaps cover back down when dragged below threshold',
        (tester) async {
      var revealed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 800,
              child: RevealGesture(
                onRevealed: () => revealed = true,
                coverContent: const Center(child: Text('COVER')),
                hiddenContent: const Center(child: Text('SECRET WORD')),
              ),
            ),
          ),
        ),
      );

      await tester.drag(find.text('COVER'), const Offset(0, -60));
      await tester.pumpAndSettle();

      expect(revealed, isFalse);
      expect(find.text('COVER'), findsOneWidget);
    });

    testWidgets('tap reveals full-screen content and hide() covers it again',
        (tester) async {
      final key = GlobalKey<RevealGestureState>();
      var revealed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 800,
              child: RevealGesture(
                key: key,
                onRevealed: () => revealed = true,
                coverContent: const Center(child: Text('COVER')),
                hiddenContent: const Center(child: Text('SECRET WORD')),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('COVER'));
      await tester.pumpAndSettle();

      expect(revealed, isTrue);
      expect(find.text('COVER'), findsNothing);

      final hideFuture = key.currentState!.hide();
      await tester.pumpAndSettle();
      await hideFuture;

      expect(find.text('COVER'), findsOneWidget);
    });
  });
}
