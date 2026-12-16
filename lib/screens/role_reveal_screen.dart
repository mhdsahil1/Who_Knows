import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/sarcastic_remarks.dart';
import '../game/game_engine.dart';
import '../models/enums.dart';
import '../models/player.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_typography.dart';
import '../widgets/countdown_dial.dart';
import '../widgets/leave_game_dialog.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_scaffold.dart';
import '../widgets/reveal_gesture.dart';
import '../widgets/secret_word_text.dart';

/// Screen 6 — Role Reveal: Pass-and-play secret role distribution
/// where the player slides the full screen upward to uncover their role.
class RoleRevealScreen extends StatefulWidget {
  const RoleRevealScreen({super.key});

  @override
  State<RoleRevealScreen> createState() => _RoleRevealScreenState();
}

class _RoleRevealScreenState extends State<RoleRevealScreen> {
  final GlobalKey<RevealGestureState> _revealKey = GlobalKey<RevealGestureState>();
  bool _isRevealed = false;
  bool _showCountdown = false;
  bool _isTransitioning = false;
  int _currentRevealedPlayerIndex = -1;

  void _onRevealed() {
    setState(() => _isRevealed = true);
  }

  Future<void> _onLeave(BuildContext context, GameEngine engine) async {
    if (_isTransitioning) return;
    final confirmed = await LeaveGameDialog.show(context);
    if (confirmed && context.mounted) {
      engine.leaveGame();
    }
  }

  Future<void> _hideAndPass(GameEngine engine, bool isLastPlayer) async {
    if (_isTransitioning) return;
    _isTransitioning = true;
    HapticFeedback.lightImpact();

    if (isLastPlayer) {
      setState(() {
        _isRevealed = false;
        _showCountdown = true;
      });
      _isTransitioning = false;
      return;
    }

    await _revealKey.currentState?.hide();
    if (!mounted) return;
    setState(() => _isRevealed = false);
    engine.nextReveal();
    _isTransitioning = false;
  }

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<GameEngine>();

    if (_showCountdown) {
      return PopScope(
        canPop: false,
        child: ResponsiveScaffold(
          child: CountdownDial(
            onComplete: () {
              engine.nextReveal();
            },
          ),
        ),
      );
    }

    final player = engine.state.currentRevealPlayer;

    if (player == null) {
      return const SizedBox.shrink();
    }

    final totalPlayers = engine.state.activePlayers.length;
    final currentIndex = engine.state.currentRevealIndex;
    final currentNumber = currentIndex + 1;
    final isLastPlayer = currentNumber >= totalPlayers;
    final playerAccent = WKColors.playerAccent(currentIndex);

    // If player index changed, ensure reveal state is reset
    if (_currentRevealedPlayerIndex != currentIndex) {
      _currentRevealedPlayerIndex = currentIndex;
      _isRevealed = false;
    }

    return PopScope(
      canPop: false, // Prevent accidental back during secret reveal
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onLeave(context, engine);
      },
      child: ResponsiveScaffold(
        child: KeyedSubtree(
          key: ValueKey('reveal_$currentIndex'),
          child: RevealGesture(
            key: _revealKey,
            accentColor: playerAccent,
            onRevealed: _onRevealed,
            coverContent: _buildCoverLayer(
              context: context,
              engine: engine,
              player: player,
              currentNumber: currentNumber,
              totalPlayers: totalPlayers,
              playerAccent: playerAccent,
            ),
            hiddenContent: _buildRevealedLayer(
              context: context,
              player: player,
              engine: engine,
              currentNumber: currentNumber,
              totalPlayers: totalPlayers,
              playerAccent: playerAccent,
              isLastPlayer: isLastPlayer,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader({
    required BuildContext context,
    required GameEngine engine,
    required int currentNumber,
    required int totalPlayers,
    required Color playerAccent,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'PLAYER ${currentNumber.toString().padLeft(2, '0')} / ${totalPlayers.toString().padLeft(2, '0')}',
              style: WKTypography.label.copyWith(
                color: WKColors.textMuted,
                letterSpacing: 2,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: playerAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: playerAccent.withValues(alpha: 0.3)),
              ),
              child: Text(
                'PASS & PLAY',
                style: WKTypography.label.copyWith(
                  fontSize: 10,
                  color: playerAccent,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onLeave(context, engine),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  color: WKColors.textMuted,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: currentNumber / totalPlayers,
            minHeight: 4,
            backgroundColor: WKColors.surface,
            valueColor: AlwaysStoppedAnimation<Color>(playerAccent),
          ),
        ),
      ],
    );
  }

  Widget _buildCoverLayer({
    required BuildContext context,
    required GameEngine engine,
    required Player player,
    required int currentNumber,
    required int totalPlayers,
    required Color playerAccent,
  }) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            _buildTopHeader(
              context: context,
              engine: engine,
              currentNumber: currentNumber,
              totalPlayers: totalPlayers,
              playerAccent: playerAccent,
            ),
            const Spacer(flex: 2),
            Text(
              'HAND PHONE TO',
              style: WKTypography.label.copyWith(
                color: WKColors.textSecondary,
                letterSpacing: 3,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              player.name.toUpperCase(),
              style: WKTypography.displayMedium.copyWith(
                fontSize: 44,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: WKColors.offWhite,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Text(
              'Only this player should look.',
              style: WKTypography.bodyMedium.copyWith(
                color: WKColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const Spacer(flex: 2),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                color: WKColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: playerAccent.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: playerAccent,
                    size: 46,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'SLIDE SCREEN UP\nTO REVEAL',
                    style: WKTypography.label.copyWith(
                      color: playerAccent,
                      fontSize: 12,
                      letterSpacing: 2,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Drag anywhere or tap',
                    style: WKTypography.bodySmall.copyWith(
                      color: WKColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(flex: 1),
            // Bottom grip handle
            Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: playerAccent.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildRevealedLayer({
    required BuildContext context,
    required Player player,
    required GameEngine engine,
    required int currentNumber,
    required int totalPlayers,
    required Color playerAccent,
    required bool isLastPlayer,
  }) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            _buildTopHeader(
              context: context,
              engine: engine,
              currentNumber: currentNumber,
              totalPlayers: totalPlayers,
              playerAccent: playerAccent,
            ),
            const Spacer(flex: 1),
            Text(
              player.name.toUpperCase(),
              style: WKTypography.headingLarge.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: WKColors.textSecondary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              'Keep your screen hidden.',
              style: WKTypography.bodySmall.copyWith(
                color: WKColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const Spacer(flex: 1),
            Flexible(
              flex: 6,
              child: SingleChildScrollView(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 30),
                  decoration: BoxDecoration(
                    color: WKColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: (player.role == PlayerRole.imposter
                              ? WKColors.red
                              : WKColors.green)
                          .withValues(alpha: 0.4),
                    ),
                  ),
                  child: _buildRoleContent(player, engine),
                ),
              ),
            ),
            const Spacer(flex: 1),
            if (_isRevealed)
              PrimaryButton(
                text: isLastPlayer ? 'START DISCUSSION' : 'HIDE & PASS',
                color: isLastPlayer ? WKColors.yellow : WKColors.offWhite,
                textColor: WKColors.black,
                icon: isLastPlayer
                    ? Icons.forum_rounded
                    : Icons.arrow_forward_rounded,
                onPressed: () => _hideAndPass(engine, isLastPlayer),
              )
            else
              const SizedBox(height: 56),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String? _resolveCivilianCategory(Player player, GameEngine engine) {
    if (engine.state.wordDistribution == WordDistribution.unique) {
      final idx = engine.state.players.indexWhere((p) => p.id == player.id);
      if (idx >= 0 && idx < engine.state.assignedChaosWords.length) {
        return engine.state.assignedChaosWords[idx].category;
      }
    }
    return engine.state.currentWord?.category;
  }

  Widget _categoryBadge(String category) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: WKColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'CATEGORY: ${category.toUpperCase()}',
        style: WKTypography.label.copyWith(
          color: WKColors.yellow,
          letterSpacing: 2,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildRoleContent(Player player, GameEngine engine) {
    final isImposter = player.role == PlayerRole.imposter;
    final accentColor = isImposter ? WKColors.red : WKColors.green;
    final civilianCategory =
        isImposter ? null : _resolveCivilianCategory(player, engine);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Role badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: accentColor, width: 1.5),
          ),
          child: Text(
            isImposter ? 'IMPOSTER' : 'CIVILIAN',
            style: WKTypography.headingSmall.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 20),

        if (isImposter) ...[
          // Imposter content
          Text(
            "YOU DON'T\nKNOW THE WORD",
            style: WKTypography.headingLarge.copyWith(
              color: WKColors.offWhite,
              height: 1.1,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (player.categoryHint != null) ...[
            _categoryBadge(player.categoryHint!),
            const SizedBox(height: 12),
          ],
          if (engine.state.settings.impostersKnowEachOther) ...[
            () {
              final totalImposters =
                  engine.state.players.where((p) => p.isImposter).length;
              if (totalImposters >= 2) {
                final teammates = engine.state.players
                    .where((p) => p.isImposter && p.id != player.id)
                    .map((p) => p.name)
                    .toList();
                if (teammates.isNotEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Text(
                          'YOUR TEAMMATES',
                          style: WKTypography.label.copyWith(
                            color: WKColors.red,
                            letterSpacing: 2,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: WKColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: WKColors.red.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            children: teammates
                                .map(
                                  (name) => Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Text(
                                      '• $name',
                                      style: WKTypography.bodyMedium.copyWith(
                                        color: WKColors.offWhite,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              }
              return const SizedBox.shrink();
            }(),
          ],
          Text(
            SarcasticRemarks.getImposterTip(player.id),
            style: WKTypography.bodyMedium.copyWith(
              color: WKColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ] else ...[
          // Civilian content
          Text(
            'YOUR SECRET WORD',
            style: WKTypography.label.copyWith(
              color: WKColors.textMuted,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 10),
          SecretWordText(
            text: player.secretWord ?? '???',
            style: WKTypography.displayLarge.copyWith(
              color: WKColors.green,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          if (civilianCategory != null) ...[
            const SizedBox(height: 14),
            _categoryBadge(civilianCategory),
          ],
          const SizedBox(height: 14),
          Text(
            SarcasticRemarks.getCivilianTip(player.id),
            style: WKTypography.bodyMedium.copyWith(
              color: WKColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
