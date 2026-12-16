import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../data/word_database.dart';
import '../game/game_engine.dart';
import '../models/enums.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_typography.dart';
import '../widgets/category_tile.dart';
import '../widgets/leave_game_dialog.dart';
import '../widgets/primary_button.dart';
import '../widgets/responsive_scaffold.dart';
import '../widgets/setup_progress.dart';
import 'associated_words_screen.dart';
import 'my_words_screen.dart';

/// Setup Step 3/3 — CHOOSE WORDS & START
/// Allows selecting word categories, toggling custom packs, and starting the game.
class CategorySelectionScreen extends StatefulWidget {
  const CategorySelectionScreen({super.key});

  @override
  State<CategorySelectionScreen> createState() =>
      _CategorySelectionScreenState();
}

class _CategorySelectionScreenState extends State<CategorySelectionScreen> {
  late Set<String> _selectedCategories;
  final List<String> _allCategories = WordDatabase.categories;

  @override
  void initState() {
    super.initState();
    final engine = context.read<GameEngine>();
    engine.myWordsService.loadWords();
    engine.associatedWordsService.loadWords();
    final current = engine.state.settings.selectedCategories;
    if (current.isNotEmpty) {
      _selectedCategories = Set<String>.from(current);
    } else {
      _selectedCategories = Set<String>.from(_allCategories);
    }
  }

  void _toggleCategory(String category) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }
    });
  }

  void _selectAll() {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedCategories = Set<String>.from(_allCategories);
    });
  }

  void _clearAll() {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedCategories.clear();
    });
  }

  void _shuffle() {
    HapticFeedback.mediumImpact();
    final rng = Random();
    final targetCount = 3 + rng.nextInt(max(1, min(6, _allCategories.length) - 2));
    final shuffled = List<String>.from(_allCategories)..shuffle(rng);
    setState(() {
      _selectedCategories = shuffled.take(targetCount).toSet();
    });
  }

  Future<void> _onLeave(GameEngine engine) async {
    final confirmed = await LeaveGameDialog.show(context);
    if (confirmed && mounted) {
      engine.leaveGame();
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _startGame(BuildContext context, GameEngine engine) {
    HapticFeedback.heavyImpact();
    engine.setSelectedCategories(_selectedCategories);
    final error = engine.startGame();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: WKColors.red,
        ),
      );
    } else {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<GameEngine>();
    final settings = engine.state.settings;
    final players = engine.state.players;
    final myWordsCount = engine.myWordsService.count;
    final assocWordsCount = engine.associatedWordsService.totalCount;

    final hasSelection = _selectedCategories.isNotEmpty ||
        (settings.myWordsEnabled && myWordsCount > 0) ||
        (settings.associatedWordsEnabled && assocWordsCount > 0);

    final modeLabel =
        settings.gameMode == GameMode.oneShotVote ? 'One-Shot' : 'Classic';
    final String imposterLabel;
    if (settings.imposterMode == ImposterMode.chaos) {
      imposterLabel = 'Chaos';
    } else if (settings.imposterMode == ImposterMode.custom) {
      imposterLabel = '${settings.customImposterCount} Imp';
    } else {
      imposterLabel = '${settings.imposterCount} Imp';
    }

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
                    const SetupProgress(step: 3, total: 3),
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
              const SizedBox(height: 20),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    // Title
                    Text(
                      'CHOOSE\nWORDS',
                      style: WKTypography.displayMedium.copyWith(
                        height: 0.95,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pick categories or custom packs.',
                      style: WKTypography.bodyMedium.copyWith(
                        color: WKColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Compact custom packs row
                    Text(
                      'CUSTOM PACKS',
                      style: WKTypography.label.copyWith(
                        color: WKColors.textMuted,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _compactPackChip(
                            title: 'MY WORDS',
                            count: myWordsCount,
                            isEnabled: settings.myWordsEnabled,
                            onToggle: () {
                              HapticFeedback.selectionClick();
                              engine.setMyWordsEnabled(!settings.myWordsEnabled);
                            },
                            onManage: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChangeNotifierProvider.value(
                                    value: engine,
                                    child: const MyWordsScreen(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _compactPackChip(
                            title: 'ASSOCIATED',
                            count: assocWordsCount,
                            isEnabled: settings.associatedWordsEnabled,
                            onToggle: () {
                              HapticFeedback.selectionClick();
                              engine.setAssociatedWordsEnabled(
                                !settings.associatedWordsEnabled,
                              );
                            },
                            onManage: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChangeNotifierProvider.value(
                                    value: engine,
                                    child: const AssociatedWordsScreen(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Categories header & count
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'CATEGORIES',
                          style: WKTypography.label.copyWith(
                            color: WKColors.textMuted,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          '${_selectedCategories.length} / ${_allCategories.length}',
                          style: WKTypography.label.copyWith(
                            color: WKColors.yellow,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Quick action buttons
                    Row(
                      children: [
                        _buildActionButton('SHUFFLE', _shuffle),
                        const SizedBox(width: 8),
                        _buildActionButton('ALL', _selectAll),
                        const SizedBox(width: 8),
                        _buildActionButton('NONE', _clearAll),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Category tiles
                    ..._allCategories.map((cat) {
                      final wordCount = WordDatabase.allWords
                          .where((w) => w.category == cat)
                          .length;
                      final isSelected = _selectedCategories.contains(cat);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CategoryTile(
                          name: cat,
                          wordCount: wordCount,
                          isSelected: isSelected,
                          onTap: () => _toggleCategory(cat),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],
                ),
              ),

              // Compact summary + START GAME button
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${players.length} Players • $modeLabel • $imposterLabel • ${_selectedCategories.length} Categories',
                      style: WKTypography.bodySmall.copyWith(
                        color: WKColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      text: 'START GAME',
                      onPressed: hasSelection
                          ? () => _startGame(context, engine)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _compactPackChip({
    required String title,
    required int count,
    required bool isEnabled,
    required VoidCallback onToggle,
    required VoidCallback onManage,
  }) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isEnabled ? WKColors.offWhite : WKColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isEnabled ? WKColors.offWhite : WKColors.blackMedium,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: WKTypography.label.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: isEnabled ? WKColors.black : WKColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count words',
                    style: WKTypography.bodySmall.copyWith(
                      fontSize: 11,
                      color: isEnabled
                          ? WKColors.black.withValues(alpha: 0.65)
                          : WKColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onManage,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: isEnabled ? WKColors.black : WKColors.yellow,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: WKColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: WKColors.blackMedium),
          ),
          child: Center(
            child: Text(
              label,
              style: WKTypography.label.copyWith(
                fontSize: 11,
                color: WKColors.textSecondary,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
