import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:who_knows/game/game_engine.dart';
import 'package:who_knows/game/role_manager.dart';
import 'package:who_knows/game/win_condition.dart';
import 'package:who_knows/game/word_manager.dart';
import 'package:who_knows/models/enums.dart';
import 'package:who_knows/screens/role_reveal_screen.dart';

void main() {
  group('RoleRevealScreen Exit Button', () {
    late GameEngine engine;

    setUp(() {
      engine = GameEngine(
        wordManager: WordManager(random: Random(42)),
        roleManager: RoleManager(random: Random(42)),
        winCondition: const WinCondition(),
      );
      engine.startNewGame();
      engine.addPlayer('Alice');
      engine.addPlayer('Bob');
      engine.addPlayer('Charlie');
      engine.startGame();
    });

    testWidgets('exit icon shows LeaveGameDialog and leaves to lobby on confirm',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: engine,
          child: const MaterialApp(
            home: RoleRevealScreen(),
          ),
        ),
      );

      expect(engine.state.phase, GamePhase.roleReveal);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('LEAVE GAME?'), findsOneWidget);

      await tester.tap(find.text('KEEP PLAYING'));
      await tester.pumpAndSettle();
      expect(engine.state.phase, GamePhase.roleReveal);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LEAVE GAME'));
      await tester.pumpAndSettle();

      expect(engine.state.phase, GamePhase.lobby);
    });
  });
}
