import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_physics.dart';
import '../theme/wk_typography.dart';

/// Large player card for voting: number + name + initial avatar.
/// Selected state: solid red background with spring pop.
class VotePlayerTile extends StatefulWidget {
  final String name;
  final int number;
  final bool isSelected;
  final VoidCallback onTap;

  const VotePlayerTile({
    super.key,
    required this.name,
    required this.number,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<VotePlayerTile> createState() => _VotePlayerTileState();
}

class _VotePlayerTileState extends State<VotePlayerTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _springController;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void didUpdateWidget(VotePlayerTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _springController.value = 0.94;
      WKPhysics.animateSpring(
        _springController,
        target: 1.0,
        spring: WKPhysics.bouncySpring,
      );
    }
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    final name = widget.name;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _springController,
        builder: (context, child) => Transform.scale(
          scale: _springController.value,
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? WKColors.red : WKColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? WKColors.red : WKColors.blackMedium,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              // Number
              SizedBox(
                width: 32,
                child: Text(
                  widget.number.toString().padLeft(2, '0'),
                  style: WKTypography.number.copyWith(
                    fontSize: 16,
                    color: isSelected
                        ? WKColors.offWhite.withValues(alpha: 0.5)
                        : WKColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Initial avatar
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isSelected
                      ? WKColors.offWhite.withValues(alpha: 0.2)
                      : WKColors.blackMedium,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: WKTypography.headingSmall.copyWith(
                      fontSize: 16,
                      color:
                          isSelected ? WKColors.offWhite : WKColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Name
              Expanded(
                child: Text(
                  name.toUpperCase(),
                  style: WKTypography.headingSmall.copyWith(
                    fontSize: 16,
                    color: isSelected ? WKColors.offWhite : WKColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_rounded,
                  color: WKColors.offWhite,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
