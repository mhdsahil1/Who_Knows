import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../data/sarcastic_remarks.dart';
import '../game/game_engine.dart';
import '../models/enums.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_physics.dart';
import '../theme/wk_typography.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_scaffold.dart';
import '../widgets/secret_word_text.dart';

/// Screen 12 & 13 — Final Result & Game Over: Celebration, secret word recap, and player roles.
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({super.key});

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _springController;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController.unbounded(vsync: this, value: 0.0);
    WKPhysics.animateSpring(
      _springController,
      target: 1.0,
      spring: WKPhysics.weightySpring,
    );
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<GameEngine>();
    final winner = engine.state.winner;
    final word = engine.state.currentWord;
    final finalGuess = engine.state.finalGuessText;
    final isCivilianWin = winner == Winner.civilians;
    final winColor = isCivilianWin ? WKColors.green : WKColors.red;

    return PopScope(
      canPop: false,
      child: ResponsiveScaffold(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Text(
                  'GAME OVER',
                  style: WKTypography.label.copyWith(
                    letterSpacing: 3,
                    color: WKColors.textMuted,
                  ),
                ),
                const SizedBox(height: 28),

                // Victory title with spring physics entrance
                AnimatedBuilder(
                  animation: _springController,
                  builder: (context, child) {
                    final progress = _springController.value;
                    return Opacity(
                      opacity: progress.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - progress)),
                        child: Transform.scale(
                          scale: 0.8 + 0.2 * progress,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    isCivilianWin ? 'CIVILIANS\nWIN' : 'IMPOSTER\nWINS',
                    style: WKTypography.displayLarge.copyWith(
                      color: winColor,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      height: 1.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  SarcasticRemarks.getGameOverSubtitle(
                    isCivilianWin: isCivilianWin,
                    finalGuessAttempted: finalGuess != null,
                    finalGuessSucceeded: !isCivilianWin && finalGuess != null,
                    seed: word?.word,
                  ),
                  style: WKTypography.bodyMedium.copyWith(
                    color: WKColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Secret Word Reveal Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WKColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WKColors.blackMedium),
                  ),
                  child: Column(
                    children: [
                      Text(
                        engine.state.wordDistribution == WordDistribution.unique
                            ? 'CHAOS WORDS (ALL DIFFERENT)'
                            : 'THE SECRET WORD WAS',
                        style: WKTypography.label.copyWith(
                          color: WKColors.textMuted,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SecretWordText(
                        text: engine.state.wordDistribution == WordDistribution.unique
                            ? 'CHAOS WORDS'
                            : (word?.word ?? '???'),
                        style: WKTypography.displayMedium.copyWith(
                          color: WKColors.yellow,
                          fontSize: engine.state.wordDistribution == WordDistribution.unique ? 24 : 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      if (word != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Category: ${word.category}',
                          style: WKTypography.bodySmall.copyWith(
                            color: WKColors.textSecondary,
                          ),
                        ),
                      ],
                      if (finalGuess != null) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(color: WKColors.blackMedium, height: 1),
                        ),
                        Text(
                          'IMPOSTER GUESSED',
                          style: WKTypography.label.copyWith(
                            color: WKColors.textMuted,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          finalGuess.toUpperCase(),
                          style: WKTypography.headingSmall.copyWith(
                            color: isCivilianWin ? WKColors.red : WKColors.green,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Player Roles Summary Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WKColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WKColors.blackMedium),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PLAYER ROLES',
                        style: WKTypography.label.copyWith(
                          color: WKColors.textMuted,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...engine.state.players.map((player) {
                        final isImp = player.isImposter;
                        final roleColor = isImp ? WKColors.red : WKColors.green;
                        final isUnique = engine.state.wordDistribution == WordDistribution.unique;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: roleColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      player.name,
                                      style: WKTypography.bodyLarge.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: player.isEliminated
                                            ? WKColors.textMuted
                                            : WKColors.textPrimary,
                                        decoration: player.isEliminated
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    if (isUnique && player.secretWord != null)
                                      Text(
                                        'Word: ${player.secretWord}',
                                        style: WKTypography.bodySmall.copyWith(
                                          color: WKColors.yellow,
                                          fontSize: 11,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: roleColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: roleColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  isImp
                                      ? 'IMPOSTER'
                                      : (player.isEliminated
                                          ? 'CIVILIAN (OUT)'
                                          : 'CIVILIAN'),
                                  style: WKTypography.label.copyWith(
                                    fontSize: 10,
                                    color: roleColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Play Again Button
                PrimaryButton(
                  text: 'PLAY AGAIN',
                  icon: Icons.replay_rounded,
                  onPressed: () => engine.playAgain(),
                ),
                const SizedBox(height: 12),

                // Home Button
                SecondaryButton(
                  text: 'HOME',
                  icon: Icons.home_rounded,
                  onPressed: () => engine.returnToLobby(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
