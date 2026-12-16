import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:who_knows/app.dart';
import 'package:who_knows/game/game_engine.dart';
import 'package:who_knows/screens/home_screen.dart';
import 'package:who_knows/screens/splash_screen.dart';

void main() {
  group('Animated Splash Screen Tests', () {
    late GameEngine engine;

    setUp(() {
      engine = GameEngine();
    });

    testWidgets('WhoKnowsApp defaults to SplashScreen when skipSplash is false',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: engine,
          child: const WhoKnowsApp(skipSplash: false),
        ),
      );

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });

    testWidgets('WhoKnowsApp routes directly to GameRouter when skipSplash is true',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: engine,
          child: const WhoKnowsApp(skipSplash: true),
        ),
      );

      expect(find.byType(GameRouter), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
    });

    testWidgets('SplashScreen contains PopScope with canPop false',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashScreen(),
        ),
      );

      final popScopeFinder = find.byWidgetPredicate(
        (widget) => widget is PopScope && widget.canPop == false,
      );
      expect(popScopeFinder, findsOneWidget);
    });

    testWidgets('SplashScreen displays SARCODE branding initially',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashScreen(),
        ),
      );

      // Advance slightly to let SARCODE fade in
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('SARCODE'), findsOneWidget);
      expect(find.text('BUILD BEYOND IDEAS'), findsOneWidget);
    });

    testWidgets('SplashScreen transitions to WHO KNOWS! stage over time',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashScreen(),
        ),
      );

      // Advance past SARCODE into WHO KNOWS! stage (~2.5s)
      await tester.pump(const Duration(milliseconds: 2600));

      expect(find.text('WHO KNOWS!'), findsOneWidget);
      expect(find.text("Everyone knows. One doesn't."), findsOneWidget);
    });

    testWidgets('Tapping anywhere triggers skip / onComplete callback',
        (tester) async {
      bool completed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onComplete: () {
              completed = true;
            },
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(completed, isFalse);

      // Tap on the screen to skip
      await tester.tap(find.byType(GestureDetector).first);
      await tester.pump();

      expect(completed, isTrue);
    });

    testWidgets('SplashScreen completes full sequence and triggers onComplete',
        (tester) async {
      bool completed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onComplete: () {
              completed = true;
            },
          ),
        ),
      );

      // Pump full duration of splash sequence
      await tester.pump(const Duration(milliseconds: 3500));

      expect(completed, isTrue);
    });

    testWidgets('SplashScreen disposes cleanly without memory leaks or errors',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashScreen(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 600));

      // Replace with another widget to trigger dispose()
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Text('Replaced')),
        ),
      );

      expect(find.text('Replaced'), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
    });
  });
}
