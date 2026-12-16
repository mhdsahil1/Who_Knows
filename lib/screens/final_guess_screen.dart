import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../game/game_engine.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_typography.dart';
import '../widgets/leave_game_dialog.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_scaffold.dart';

/// Screen 11 — Final Guess: Caught Imposter's dramatic last chance to steal victory.
class FinalGuessScreen extends StatefulWidget {
  const FinalGuessScreen({super.key});

  @override
  State<FinalGuessScreen> createState() => _FinalGuessScreenState();
}

class _FinalGuessScreenState extends State<FinalGuessScreen> {
  final _guessController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  void _submitGuess(GameEngine engine) {
    final guess = _guessController.text.trim();
    if (guess.isEmpty) {
      setState(() => _errorText = 'Please enter your guess');
      return;
    }
    HapticFeedback.heavyImpact();
    engine.submitFinalGuess(guess);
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
    final caughtImposter = engine.state.caughtImposter;

    if (caughtImposter == null) {
      return const SizedBox.shrink();
    }

    final accusedImposters = engine.state.selectedAccusedPlayers
        .where((p) => p.isImposter)
        .toList();
    final caughtImposters =
        accusedImposters.isNotEmpty ? accusedImposters : [caughtImposter];
    final isMulti = caughtImposters.length > 1;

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
                      'FINAL GUESS',
                      style: WKTypography.label.copyWith(
                        letterSpacing: 3,
                        color: WKColors.red,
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

                Text(
                  caughtImposters.map((p) => p.name.toUpperCase()).join(' & '),
                  style: WKTypography.displayLarge.copyWith(
                    fontSize: isMulti ? 32 : 42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  isMulti
                      ? 'You were exposed. Time to guess their word and pretend it was all calculated.'
                      : 'You were exposed. Time to guess their word and act like it was all part of the plan.',
                  style: WKTypography.bodyMedium.copyWith(
                    color: WKColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                if (caughtImposter.categoryHint != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: WKColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: WKColors.blackMedium),
                    ),
                    child: Text(
                      'CATEGORY: ${caughtImposter.categoryHint!.toUpperCase()}',
                      style: WKTypography.label.copyWith(
                        color: WKColors.yellow,
                        letterSpacing: 2,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                Text(
                  'WHAT WAS THE SECRET WORD?',
                  style: WKTypography.label.copyWith(
                    color: WKColors.textMuted,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 14),

                TextField(
                  controller: _guessController,
                  textCapitalization: TextCapitalization.words,
                  textAlign: TextAlign.center,
                  style: WKTypography.headingMedium.copyWith(
                    color: WKColors.offWhite,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Type secret word...',
                    hintStyle: WKTypography.bodyLarge.copyWith(
                      color: WKColors.textMuted,
                    ),
                    errorText: _errorText,
                    filled: true,
                    fillColor: WKColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WKColors.blackMedium),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WKColors.blackMedium),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WKColors.red, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                  ),
                  onSubmitted: (_) => _submitGuess(engine),
                ),
                const Spacer(flex: 2),

                DangerButton(
                  text: 'SUBMIT GUESS',
                  icon: Icons.send_rounded,
                  onPressed: () => _submitGuess(engine),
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
