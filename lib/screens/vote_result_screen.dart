import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/sarcastic_remarks.dart';
import '../game/game_engine.dart';
import '../models/enums.dart';
import '../models/player.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_physics.dart';
import '../theme/wk_typography.dart';
import '../widgets/leave_game_dialog.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_scaffold.dart';

/// Screen 10 — Elimination Result: High-stakes dramatic role reveal of the eliminated player.
class VoteResultScreen extends StatefulWidget {
  const VoteResultScreen({super.key});

  @override
  State<VoteResultScreen> createState() => _VoteResultScreenState();
}

class _VoteResultScreenState extends State<VoteResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _springController;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController.unbounded(vsync: this, value: 0.72);
    WKPhysics.animateSpring(
      _springController,
      target: 1.0,
      spring: WKPhysics.bouncySpring,
    );
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  Future<void> _onLeave(BuildContext context, GameEngine engine) async {
    final confirmed = await LeaveGameDialog.show(context);
    if (confirmed && context.mounted) {
      engine.leaveGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<GameEngine>();
    final isOneShot = engine.state.settings.gameMode == GameMode.oneShotVote;
    final accusedPlayers = engine.state.selectedAccusedPlayers.isNotEmpty
        ? engine.state.selectedAccusedPlayers
        : (engine.getLastEliminatedPlayer() != null
            ? [engine.getLastEliminatedPlayer()!]
            : <Player>[]);

    if (accusedPlayers.isEmpty) {
      return const SizedBox.shrink();
    }

    final isMulti = accusedPlayers.length > 1;
    final totalImpostersCount =
        engine.state.players.where((p) => p.isImposter).length;
    final remainingImpostersCount = engine.state.activeImposters.length;
    final caughtInVoteCount = accusedPlayers.where((p) => p.isImposter).length;
    final civiliansInVoteCount = accusedPlayers.length - caughtInVoteCount;
    final allAreImposters = caughtInVoteCount == accusedPlayers.length;
    final isMixedClassic =
        !isOneShot && isMulti && caughtInVoteCount > 0 && civiliansInVoteCount > 0;
    final caughtImposterThisRound = isOneShot
        ? (allAreImposters && accusedPlayers.length == totalImpostersCount)
        : caughtInVoteCount > 0;
    final allImpostersCaught = isOneShot
        ? caughtImposterThisRound
        : (caughtImposterThisRound &&
            remainingImpostersCount == 0 &&
            engine.state.winner != Winner.imposters);
    final impostersWonOnVote = engine.state.winner == Winner.imposters;

    final Color accentColor;
    final Color badgeTextColor;
    if (isMixedClassic) {
      accentColor = WKColors.yellow;
      badgeTextColor = WKColors.black;
    } else if (caughtImposterThisRound) {
      accentColor = WKColors.red;
      badgeTextColor = WKColors.offWhite;
    } else {
      accentColor = WKColors.green;
      badgeTextColor = WKColors.black;
    }

    final String badgeText;
    if (isOneShot) {
      badgeText = isMulti
          ? (caughtImposterThisRound ? 'IMPOSTERS CAUGHT!' : 'NOT ALL IMPOSTERS')
          : (caughtImposterThisRound ? 'IMPOSTER CAUGHT!' : 'INNOCENT CIVILIAN');
    } else if (isMixedClassic) {
      badgeText = '$caughtInVoteCount IMPOSTER, $civiliansInVoteCount INNOCENT';
    } else if (caughtImposterThisRound) {
      badgeText =
          caughtInVoteCount > 1 ? 'IMPOSTERS CAUGHT!' : 'IMPOSTER CAUGHT!';
    } else {
      badgeText = isMulti ? 'INNOCENT CIVILIANS' : 'INNOCENT CIVILIAN';
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onLeave(context, engine);
      },
      child: ResponsiveScaffold(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Row(
                  children: [
                    const SizedBox(width: 22),
                    const Spacer(),
                    Text(
                      'ELIMINATION REVEAL',
                      style: WKTypography.label.copyWith(
                        letterSpacing: 3,
                        color: WKColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onLeave(context, engine),
                      child: const Icon(
                        Icons.close_rounded,
                        color: WKColors.textMuted,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const Spacer(flex: 1),

                // Eliminated player name(s)
                Text(
                  accusedPlayers.map((p) => p.name.toUpperCase()).join(' & '),
                  style: WKTypography.displayLarge.copyWith(
                    fontSize: isMulti ? 32 : 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Text(
                  isMulti ? 'WERE THE...' : 'WAS THE...',
                  style: WKTypography.label.copyWith(
                    color: WKColors.textSecondary,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 20),

                // Dramatic Role Reveal with Spring Physics
                AnimatedBuilder(
                  animation: _springController,
                  builder: (context, child) {
                    final fade =
                        ((_springController.value - 0.72) / 0.28).clamp(0.0, 1.0);
                    return Transform.scale(
                      scale: _springController.value,
                      child: Opacity(
                        opacity: fade,
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      badgeText,
                      style: WKTypography.displayMedium.copyWith(
                        color: badgeTextColor,
                        fontSize: isMulti ? 22 : 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                if (isMixedClassic) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: accusedPlayers.map((p) {
                      final color = p.isImposter ? WKColors.red : WKColors.green;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: color.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          '${p.name.toUpperCase()} • ${p.isImposter ? "IMPOSTER" : "CIVILIAN"}',
                          style: WKTypography.label.copyWith(
                            fontSize: 11,
                            color: color,
                            letterSpacing: 1,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 24),

                // Reaction Card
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
                        caughtImposterThisRound
                            ? SarcasticRemarks.getImposterCaughtRemark(accusedPlayers.first.id)
                            : SarcasticRemarks.getCivilianEliminatedRemark(accusedPlayers.first.id),
                        style: WKTypography.bodyMedium.copyWith(
                          color: WKColors.yellow,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _buildResultMessage(
                          isOneShot: isOneShot,
                          isMulti: isMulti,
                          caughtImposterThisRound: caughtImposterThisRound,
                          allImpostersCaught: allImpostersCaught,
                          impostersWonOnVote: impostersWonOnVote,
                          remainingImpostersCount: remainingImpostersCount,
                          finalGuessEnabled: engine.state.finalGuessEnabled,
                        ),
                        style: WKTypography.bodySmall.copyWith(
                          color: WKColors.textSecondary,
                          height: 1.35,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),

                // Primary CTA
                PrimaryButton(
                  text: allImpostersCaught
                      ? (engine.state.finalGuessEnabled
                          ? 'FINAL GUESS'
                          : 'VIEW RESULTS')
                      : (impostersWonOnVote
                          ? 'VIEW RESULTS'
                          : 'CONTINUE DISCUSSION'),
                  color: (allImpostersCaught || impostersWonOnVote)
                      ? WKColors.red
                      : WKColors.green,
                  textColor: (allImpostersCaught || impostersWonOnVote)
                      ? WKColors.offWhite
                      : WKColors.black,
                  icon: allImpostersCaught
                      ? (engine.state.finalGuessEnabled
                          ? Icons.psychology_rounded
                          : Icons.emoji_events_rounded)
                      : (impostersWonOnVote
                          ? Icons.emoji_events_rounded
                          : Icons.forum_rounded),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    engine.proceedFromVoteResult();
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _buildResultMessage({
    required bool isOneShot,
    required bool isMulti,
    required bool caughtImposterThisRound,
    required bool allImpostersCaught,
    required bool impostersWonOnVote,
    required int remainingImpostersCount,
    required bool finalGuessEnabled,
  }) {
    if (caughtImposterThisRound) {
      if (!allImpostersCaught) {
        return remainingImpostersCount == 1
            ? '1 imposter remaining. Another one to go!'
            : '$remainingImpostersCount imposters remaining. Another one to go!';
      }
      if (finalGuessEnabled) {
        return isMulti
            ? 'One last chance for the Imposters to guess the secret word...'
            : 'One last chance for the Imposter to guess the secret word...';
      }
      return isMulti
          ? 'All imposters caught! Civilians win!'
          : 'Imposter caught! Civilians win!';
    }

    if (isOneShot) {
      return isMulti
          ? 'With only one vote available, the Imposters take the victory!'
          : 'With only one vote available, the Imposter takes the win!';
    }

    if (impostersWonOnVote) {
      return 'Only 1 civilian remains — the Imposters take the win!';
    }

    return remainingImpostersCount > 1
        ? 'The Imposters are still sitting at this table.'
        : 'The real Imposter is still sitting at this table.';
  }
}
