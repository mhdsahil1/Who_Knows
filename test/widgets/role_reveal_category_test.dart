import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:who_knows/game/game_engine.dart';
import 'package:who_knows/game/role_manager.dart';
import 'package:who_knows/game/win_condition.dart';
import 'package:who_knows/game/word_manager.dart';
import 'package:who_knows/screens/role_reveal_screen.dart';

void main() {
  group('RoleRevealScreen Category Display', () {
    GameEngine createStartedGame({required bool showHintToImposter}) {
      final engine = GameEngine(
        wordManager: WordManager(random: Random(42)),
        roleManager: RoleManager(random: Random(42)),
        winCondition: const WinCondition(),
      );
      engine.startNewGame();
      engine.addPlayer('Alice');
      engine.addPlayer('Bob');
      engine.addPlayer('Charlie');
      engine.setShowHintToImposter(showHintToImposter);
      engine.startGame();
      return engine;
    }

    testWidgets('civilians see category even when imposter hint toggle is OFF',
        (tester) async {
      final engine = createStartedGame(showHintToImposter: false);
      final category = engine.state.currentWord!.category.toUpperCase();

      // Move to a civilian reveal index
      while (engine.state.currentRevealPlayer!.isImposter) {
        engine.nextReveal();
      }

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: engine,
          child: const MaterialApp(home: RoleRevealScreen()),
        ),
      );

      expect(find.text('CATEGORY: $category'), findsOneWidget);
    });

    testWidgets('imposter sees category only when hint toggle is ON',
        (tester) async {
      final engineOff = createStartedGame(showHintToImposter: false);
      final catOff = engineOff.state.currentWord!.category.toUpperCase();
      while (!engineOff.state.currentRevealPlayer!.isImposter) {
        engineOff.nextReveal();
      }

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: engineOff,
          child: const MaterialApp(home: RoleRevealScreen()),
        ),
      );
      expect(find.text('CATEGORY: $catOff'), findsNothing);

      final engineOn = createStartedGame(showHintToImposter: true);
      final catOn = engineOn.state.currentWord!.category.toUpperCase();
      while (!engineOn.state.currentRevealPlayer!.isImposter) {
        engineOn.nextReveal();
      }

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: engineOn,
          child: const MaterialApp(home: RoleRevealScreen()),
        ),
      );
      expect(find.text('CATEGORY: $catOn'), findsOneWidget);
    });
  });
}
