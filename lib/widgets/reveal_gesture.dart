import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_physics.dart';
import '../theme/wk_typography.dart';

/// Full-screen (or card-sized) vertical swipe-to-reveal interaction.
///
/// When [coverContent] is provided, the entire cover layer slides upward
/// across the whole screen like a physical curtain to uncover [hiddenContent].
/// Uses spring-physics simulation for velocity-aware snapping and overshoot.
class RevealGesture extends StatefulWidget {
  final Widget hiddenContent;
  final Widget? coverContent;
  final VoidCallback onRevealed;
  final Color accentColor;

  const RevealGesture({
    super.key,
    required this.hiddenContent,
    this.coverContent,
    required this.onRevealed,
    this.accentColor = WKColors.offWhite,
  });

  @override
  State<RevealGesture> createState() => RevealGestureState();
}

class RevealGestureState extends State<RevealGesture>
    with SingleTickerProviderStateMixin {
  double _dragProgress = 0.0; // 0 = covered, 1 = fully uncovered
  bool _isRevealed = false;
  late AnimationController _snapController;
  static const double _revealThreshold = 0.35;
  double _lastDragSpan = 320.0;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController.unbounded(vsync: this, value: 0.0);
    _snapController.addListener(() {
      setState(() {
        _dragProgress = _snapController.value;
      });
    });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  /// Slides the cover back down over the screen before advancing to the next player.
  Future<void> hide() async {
    if (!mounted) return;
    _isRevealed = false;
    final ticker = WKPhysics.animateSpring(
      _snapController,
      target: 0.0,
      spring: WKPhysics.snappySpring,
    );
    await Future.any([
      ticker.orCancel.catchError((_) {}),
      Future<void>.delayed(const Duration(milliseconds: 220)),
    ]);
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_isRevealed) return;
    _snapController.stop();
    setState(() {
      // Negative dy = upward drag → increase progress
      _dragProgress =
          (_dragProgress - (details.primaryDelta ?? 0.0) / _lastDragSpan)
              .clamp(0.0, 1.0);
      _snapController.value = _dragProgress;
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if (_isRevealed) return;
    final velocity = -(details.primaryVelocity ?? 0.0) / _lastDragSpan;
    final shouldReveal = _dragProgress >= _revealThreshold ||
        (velocity > 1.5 && _dragProgress > 0.08);

    if (shouldReveal) {
      _isRevealed = true;
      HapticFeedback.mediumImpact();
      widget.onRevealed();
      WKPhysics.animateSpring(
        _snapController,
        target: 1.0,
        velocity: velocity.clamp(0.0, 6.0),
        spring: WKPhysics.bouncySpring,
      );
    } else {
      WKPhysics.animateSpring(
        _snapController,
        target: 0.0,
        velocity: velocity.clamp(-6.0, 2.0),
        spring: WKPhysics.snappySpring,
      );
    }
  }

  void _onTapReveal() {
    if (_isRevealed) return;
    _isRevealed = true;
    HapticFeedback.mediumImpact();
    widget.onRevealed();
    WKPhysics.animateSpring(
      _snapController,
      target: 1.0,
      spring: WKPhysics.bouncySpring,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.coverContent != null) {
      return _buildFullScreenCurtain(context);
    }
    return _buildCompactCard(context);
  }

  Widget _buildFullScreenCurtain(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight.isFinite && constraints.maxHeight > 0
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height;
        _lastDragSpan = (height * 0.7).clamp(240.0, 560.0);

        final clampedProgress = _dragProgress.clamp(0.0, 1.0);
        final coverOffsetY = -_dragProgress * height;
        final isCoverOffscreen = _isRevealed && clampedProgress >= 0.99;

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Bottom layer: full-screen revealed role & word
              Transform.scale(
                scale: 0.97 + 0.03 * _dragProgress,
                child: widget.hiddenContent,
              ),

              // Top layer: full-screen cover that slides upward with the finger
              if (!isCoverOffscreen)
                IgnorePointer(
                  ignoring: _isRevealed,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: _onVerticalDragUpdate,
                    onVerticalDragEnd: _onVerticalDragEnd,
                    onTap: _onTapReveal,
                    child: Transform.translate(
                      offset: Offset(0, coverOffsetY),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: WKColors.black,
                          border: Border(
                            bottom: BorderSide(
                              color: widget.accentColor.withValues(alpha: 0.55),
                              width: 2,
                            ),
                          ),
                        ),
                        child: widget.coverContent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompactCard(BuildContext context) {
    _lastDragSpan = 250.0;
    final clampedProgress = _dragProgress.clamp(0.0, 1.0);
    final arrowRotation = clampedProgress * 3.14159;
    final arrowOpacity = (1.0 - clampedProgress * 0.7).clamp(0.3, 1.0);
    final arrowScale = (1.0 - clampedProgress * 0.3).clamp(0.7, 1.0);

    return GestureDetector(
      onVerticalDragUpdate: _onVerticalDragUpdate,
      onVerticalDragEnd: _onVerticalDragEnd,
      onTap: !_isRevealed ? _onTapReveal : null,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 220),
        decoration: BoxDecoration(
          color: WKColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                widget.accentColor.withValues(alpha: 0.15 + clampedProgress * 0.35),
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: clampedProgress,
              child: Transform.translate(
                offset: Offset(0, 28 * (1 - _dragProgress)),
                child: Transform.scale(
                  scale: 0.95 + 0.05 * _dragProgress,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: widget.hiddenContent,
                  ),
                ),
              ),
            ),
            if (!_isRevealed || clampedProgress < 1.0)
              Opacity(
                opacity: _isRevealed
                    ? (1.0 - clampedProgress).clamp(0.0, 1.0)
                    : arrowOpacity,
                child: Transform.scale(
                  scale: arrowScale,
                  child: Transform.rotate(
                    angle: arrowRotation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.keyboard_arrow_up_rounded,
                          color: widget.accentColor,
                          size: 48,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isRevealed ? '' : 'SLIDE UP\nTO REVEAL',
                          style: WKTypography.label.copyWith(
                            color: widget.accentColor.withValues(alpha: 0.7),
                            fontSize: 11,
                            letterSpacing: 2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
