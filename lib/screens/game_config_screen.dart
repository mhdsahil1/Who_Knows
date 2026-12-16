import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../game/game_engine.dart';
import '../models/enums.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_typography.dart';
import '../widgets/info_button.dart';
import '../widgets/leave_game_dialog.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_scaffold.dart';
import '../widgets/setup_progress.dart';
import '../widgets/toggle_option.dart';
import 'category_selection_screen.dart';

/// Setup Step 2/3 — GAME SETUP
/// Combines game mode, imposter count, and collapsible advanced rules.
class GameConfigScreen extends StatefulWidget {
  const GameConfigScreen({super.key});

  @override
  State<GameConfigScreen> createState() => _GameConfigScreenState();
}

class _GameConfigScreenState extends State<GameConfigScreen> {
  bool _showAdvancedRules = false;

  Future<void> _onLeave(GameEngine engine) async {
    final confirmed = await LeaveGameDialog.show(context);
    if (confirmed && mounted) {
      engine.leaveGame();
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<GameEngine>();
    final settings = engine.state.settings;
    final playerCount = engine.state.players.length;
    final isChaos = settings.imposterMode == ImposterMode.chaos;
    final isCustom = settings.imposterMode == ImposterMode.custom && !isChaos;
    final isFixed1 = settings.imposterMode == ImposterMode.fixed &&
        settings.imposterCount == 1 &&
        !isChaos;
    final isFixed2 = settings.imposterMode == ImposterMode.fixed &&
        settings.imposterCount == 2 &&
        !isChaos;

    final maxImposters = (playerCount - 1).clamp(1, playerCount);
    final recommendedIsTwo = playerCount >= 6;
    final showTeamwork = isChaos ||
        isFixed2 ||
        (isCustom && settings.customImposterCount >= 2);

    final advancedSummaryParts = <String>[
      'Final Guess ${settings.finalGuessEnabled ? "ON" : "OFF"}',
      'Hints ${settings.showHintToImposter ? "ON" : "OFF"}',
    ];

    return PopScope(
      canPop: true,
      child: ResponsiveScaffold(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              // Header row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: WKColors.textMuted,
                        size: 24,
                      ),
                    ),
                    const Spacer(),
                    const SetupProgress(step: 2, total: 3),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _onLeave(engine),
                      child: const Icon(
                        Icons.close_rounded,
                        color: WKColors.textMuted,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    // Title
                    Text(
                      'GAME\nSETUP',
                      style: WKTypography.displayMedium.copyWith(
                        height: 0.95,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose your mode and how many imposters.',
                      style: WKTypography.bodyMedium.copyWith(
                        color: WKColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section: Game Mode (2 side-by-side cards)
                    _sectionLabel('GAME MODE'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _modeCard(
                            title: 'CLASSIC',
                            subtitle: 'Vote until caught',
                            icon: Icons.replay_rounded,
                            isSelected: settings.gameMode == GameMode.classic,
                            onTap: () => engine.setGameMode(GameMode.classic),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _modeCard(
                            title: 'ONE-SHOT',
                            subtitle: 'One vote only',
                            icon: Icons.adjust_rounded,
                            isSelected:
                                settings.gameMode == GameMode.oneShotVote,
                            onTap: () =>
                                engine.setGameMode(GameMode.oneShotVote),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Section: Imposters (2x2 compact grid)
                    Row(
                      children: [
                        _sectionLabel('IMPOSTERS'),
                        const SizedBox(width: 8),
                        const InfoButton(
                          title: 'IMPOSTERS',
                          explanation:
                              'Imposters do not know the secret word. Choose a fixed count, set a custom count, or pick Chaos for a surprise.',
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _imposterCard(
                            title: '1 IMPOSTER',
                            subtitle: recommendedIsTwo ? 'Classic' : 'Recommended',
                            isSelected: isFixed1,
                            onTap: () {
                              engine.setImposterMode(ImposterMode.fixed);
                              engine.setImposterCount(1);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _imposterCard(
                            title: '2 IMPOSTERS',
                            subtitle: recommendedIsTwo ? 'Recommended' : '7+ players',
                            isSelected: isFixed2,
                            onTap: () {
                              engine.setImposterMode(ImposterMode.fixed);
                              engine.setImposterCount(2);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _imposterCard(
                            title: 'CUSTOM',
                            subtitle: isCustom
                                ? '${settings.customImposterCount} of $playerCount'
                                : 'Pick 0–$maxImposters',
                            isSelected: isCustom,
                            onTap: () =>
                                engine.setImposterMode(ImposterMode.custom),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _imposterCard(
                            title: 'CHAOS',
                            subtitle: 'Random ???',
                            isSelected: isChaos,
                            accentColor: WKColors.yellow,
                            onTap: () =>
                                engine.setImposterMode(ImposterMode.chaos),
                          ),
                        ),
                      ],
                    ),

                    // Inline Custom Count Stepper
                    if (isCustom) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: WKColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: WKColors.blackMedium),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CUSTOM IMPOSTERS',
                              style: WKTypography.label.copyWith(
                                color: WKColors.textSecondary,
                                letterSpacing: 1.5,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                  ),
                                  color: WKColors.yellow,
                                  onPressed: settings.customImposterCount > 0
                                      ? () {
                                          HapticFeedback.lightImpact();
                                          engine.setCustomImposterCount(
                                            settings.customImposterCount - 1,
                                          );
                                        }
                                      : null,
                                ),
                                Text(
                                  '${settings.customImposterCount}',
                                  style: WKTypography.number.copyWith(
                                    fontSize: 18,
                                    color: WKColors.offWhite,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                  ),
                                  color: WKColors.yellow,
                                  onPressed:
                                      settings.customImposterCount < playerCount
                                          ? () {
                                              HapticFeedback.lightImpact();
                                              engine.setCustomImposterCount(
                                                settings.customImposterCount +
                                                    1,
                                              );
                                            }
                                          : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Chaos Words toggle (only visible if Chaos Mode is selected)
                    if (isChaos) ...[
                      const SizedBox(height: 12),
                      ToggleOption(
                        label: 'EVERYONE DIFFERENT',
                        subtitle:
                            settings.wordDistribution == WordDistribution.unique
                                ? 'Each player gets a different secret word'
                                : 'All civilians share one secret word',
                        value:
                            settings.wordDistribution == WordDistribution.unique,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          engine.setWordDistribution(
                            val
                                ? WordDistribution.unique
                                : WordDistribution.shared,
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Collapsible Advanced Rules
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _showAdvancedRules = !_showAdvancedRules);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: WKColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _showAdvancedRules
                                ? WKColors.yellow.withValues(alpha: 0.5)
                                : WKColors.blackMedium,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ADVANCED RULES',
                                    style: WKTypography.headingSmall.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    advancedSummaryParts.join(' • '),
                                    style: WKTypography.bodySmall.copyWith(
                                      color: WKColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              _showAdvancedRules
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: WKColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_showAdvancedRules) ...[
                      const SizedBox(height: 10),
                      ToggleOption(
                        label: 'FINAL GUESS',
                        subtitle: 'Caught Imposter can guess word to steal win',
                        value: settings.finalGuessEnabled,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          engine.setFinalGuessEnabled(val);
                        },
                      ),
                      const SizedBox(height: 10),
                      ToggleOption(
                        label: 'CATEGORY HINT',
                        subtitle: 'Imposter sees category name as a clue',
                        value: settings.showHintToImposter,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          engine.setShowHintToImposter(val);
                        },
                      ),
                      const SizedBox(height: 10),
                      ToggleOption(
                        label: 'IMPOSTER START',
                        subtitle: 'Can the Imposter give the first clue?',
                        value: settings.canImposterStart,
                        trueText: 'YES',
                        falseText: 'NO',
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          engine.setCanImposterStart(val);
                        },
                      ),
                      if (showTeamwork) ...[
                        const SizedBox(height: 10),
                        ToggleOption(
                          label: 'TEAMWORK',
                          subtitle:
                              'Imposters see teammate names during role reveal',
                          value: settings.impostersKnowEachOther,
                          trueText: 'YES',
                          falseText: 'NO',
                          onChanged: (val) {
                            HapticFeedback.selectionClick();
                            engine.setImpostersKnowEachOther(val);
                          },
                        ),
                      ],
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),

              // NEXT CTA
              Padding(
                padding: const EdgeInsets.all(24),
                child: PrimaryButton(
                  text: 'NEXT',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: engine,
                          child: const CategorySelectionScreen(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: WKTypography.label.copyWith(
        color: WKColors.textMuted,
        letterSpacing: 2,
      ),
    );
  }

  Widget _modeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? WKColors.offWhite : WKColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? WKColors.offWhite : WKColors.blackMedium,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: isSelected ? WKColors.black : WKColors.yellow,
              size: 20,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: WKTypography.headingSmall.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: isSelected ? WKColors.black : WKColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: WKTypography.bodySmall.copyWith(
                fontSize: 11,
                color: isSelected
                    ? WKColors.black.withValues(alpha: 0.65)
                    : WKColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imposterCard({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    Color? accentColor,
  }) {
    final activeBg = accentColor ?? WKColors.offWhite;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : WKColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? activeBg : WKColors.blackMedium,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: WKTypography.headingSmall.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: isSelected ? WKColors.black : WKColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: WKTypography.bodySmall.copyWith(
                fontSize: 11,
                color: isSelected
                    ? WKColors.black.withValues(alpha: 0.65)
                    : WKColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
