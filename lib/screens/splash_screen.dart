import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../app.dart';
import '../theme/wk_colors.dart';
import '../theme/wk_typography.dart';

/// Cinematic animated splash sequence:
/// 1. SARCODE Studio branding with animated emblem & typography.
/// 2. WHO KNOWS! brand identity with animated observer eye reveal.
/// 3. Seamless transition to [GameRouter] (HomeScreen).
class SplashScreen extends StatefulWidget {
  final VoidCallback? onComplete;

  const SplashScreen({
    super.key,
    this.onComplete,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // ── SARCODE Animations (0.00 – 0.48) ────────────────
  late final Animation<double> _sarcodeFadeIn;
  late final Animation<double> _sarcodeScale;
  late final Animation<double> _sarcodeLine;
  late final Animation<double> _sarcodeSubtitleFade;
  late final Animation<double> _sarcodeFadeOut;

  // ── WHO KNOWS! Animations (0.45 – 1.00) ─────────────
  late final Animation<double> _whoKnowsFadeIn;
  late final Animation<double> _eyeOpen;
  late final Animation<double> _eyePupilScale;
  late final Animation<double> _titleFade;
  late final Animation<double> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _finalFadeOut;

  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );

    // ── SARCODE sequence ─────────────────────────────
    _sarcodeFadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.16, curve: Curves.easeOut),
      ),
    );

    _sarcodeScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.25, curve: Curves.easeOutCubic),
      ),
    );

    _sarcodeLine = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.28, curve: Curves.easeOutQuad),
      ),
    );

    _sarcodeSubtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.32, curve: Curves.easeIn),
      ),
    );

    _sarcodeFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.38, 0.48, curve: Curves.easeInOut),
      ),
    );

    // ── WHO KNOWS! sequence ──────────────────────────
    _whoKnowsFadeIn = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.46, 0.58, curve: Curves.easeIn),
      ),
    );

    // The eye starts shut and blinks open with an organic spring curve
    _eyeOpen = Tween<double>(begin: 0.04, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.50, 0.72, curve: Curves.easeOutBack),
      ),
    );

    _eyePupilScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.56, 0.76, curve: Curves.easeOutCubic),
      ),
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.66, 0.80, curve: Curves.easeOut),
      ),
    );

    _titleSlide = Tween<double>(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.66, 0.82, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.74, 0.88, curve: Curves.easeOut),
      ),
    );

    _finalFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.94, 1.00, curve: Curves.easeIn),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });

    _controller.forward();
  }

  void _finishSplash() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const GameRouter(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finishSplash, // Tap anywhere to skip instantly
        child: Scaffold(
          backgroundColor: WKColors.black,
          body: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Stage 1: SARCODE Branding
                  if (_controller.value < 0.50)
                    Opacity(
                      opacity: (_sarcodeFadeIn.value * _sarcodeFadeOut.value)
                          .clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: _sarcodeScale.value,
                        child: _buildSarcodeStage(),
                      ),
                    ),

                  // Stage 2: WHO KNOWS! Identity & Animated Eye
                  if (_controller.value >= 0.44)
                    Opacity(
                      opacity: (_whoKnowsFadeIn.value * _finalFadeOut.value)
                          .clamp(0.0, 1.0),
                      child: _buildWhoKnowsStage(),
                    ),

                  // Subtle skip hint at the bottom
                  Positioned(
                    bottom: 28,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Text(
                        'TAP TO SKIP',
                        style: WKTypography.label.copyWith(
                          color: WKColors.textMuted.withValues(alpha: 0.35),
                          letterSpacing: 2.5,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// SARCODE studio mark & slogan
  Widget _buildSarcodeStage() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated geometric brand emblem
          CustomPaint(
            size: const Size(80, 80),
            painter: _SarcodeEmblemPainter(
              progress: _sarcodeFadeIn.value,
            ),
          ),
          const SizedBox(height: 28),
          // Studio Name
          Text(
            'SARCODE',
            style: WKTypography.displayMedium.copyWith(
              color: WKColors.offWhite,
              letterSpacing: 8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          // Expanding accent divider
          Container(
            height: 2,
            width: 140 * _sarcodeLine.value,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  WKColors.yellow.withValues(alpha: 0.9),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Subtitle
          Opacity(
            opacity: _sarcodeSubtitleFade.value,
            child: Text(
              'BUILD BEYOND IDEAS',
              style: WKTypography.label.copyWith(
                color: WKColors.textSecondary,
                letterSpacing: 4,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// WHO KNOWS! eye opening & title reveal
  Widget _buildWhoKnowsStage() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated Observer Eye that opens dynamically
          SizedBox(
            width: 190,
            height: 150,
            child: CustomPaint(
              painter: _AnimatedEyePainter(
                openProgress: _eyeOpen.value,
                pupilScale: _eyePupilScale.value,
                color: WKColors.offWhite,
                accentColor: WKColors.yellow,
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Title
          Transform.translate(
            offset: Offset(0, _titleSlide.value),
            child: Opacity(
              opacity: _titleFade.value,
              child: Text(
                'WHO KNOWS!',
                style: WKTypography.displayLarge.copyWith(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 5,
                  height: 1.0,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Tagline
          Opacity(
            opacity: _taglineFade.value,
            child: Text(
              'Everyone knows. One doesn\'t.',
              style: WKTypography.bodyLarge.copyWith(
                color: WKColors.textSecondary,
                fontSize: 15,
                letterSpacing: 1,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for the futuristic SARCODE emblem
class _SarcodeEmblemPainter extends CustomPainter {
  final double progress;

  _SarcodeEmblemPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Glowing outer hexagon
    final hexPaint = Paint()
      ..color = WKColors.yellow.withValues(alpha: 0.85 * progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (i * 60 - 30) * math.pi / 180;
      final x = center.dx + (radius * 0.88) * math.cos(angle);
      final y = center.dy + (radius * 0.88) * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, hexPaint);

    // Inner geometric S-cut lines
    final sPaint = Paint()
      ..color = WKColors.offWhite.withValues(alpha: progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final sPath = Path();
    final w = radius * 0.45;
    final h = radius * 0.45;

    // Top loop of S
    sPath.moveTo(center.dx + w * 0.7, center.dy - h);
    sPath.lineTo(center.dx - w * 0.6, center.dy - h);
    sPath.lineTo(center.dx - w * 0.6, center.dy);
    sPath.lineTo(center.dx + w * 0.6, center.dy);
    sPath.lineTo(center.dx + w * 0.6, center.dy + h);
    sPath.lineTo(center.dx - w * 0.7, center.dy + h);

    canvas.drawPath(sPath, sPaint);

    // Center radiant point
    canvas.drawCircle(
      center,
      3.0 * progress,
      Paint()..color = WKColors.yellow.withValues(alpha: progress),
    );
  }

  @override
  bool shouldRepaint(_SarcodeEmblemPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Dynamic Observer Eye that animates open and reveals pupil
class _AnimatedEyePainter extends CustomPainter {
  final double openProgress;
  final double pupilScale;
  final Color color;
  final Color accentColor;

  _AnimatedEyePainter({
    required this.openProgress,
    required this.pupilScale,
    required this.color,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final eyeWidth = size.width * 0.44;
    // Eyelids open dynamically based on openProgress
    final eyeHeight = size.height * 0.28 * openProgress.clamp(0.02, 1.2);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    // Upper eyelid arc
    final upperPath = Path();
    upperPath.moveTo(center.dx - eyeWidth, center.dy);
    upperPath.quadraticBezierTo(
      center.dx,
      center.dy - eyeHeight * 1.8,
      center.dx + eyeWidth,
      center.dy,
    );
    canvas.drawPath(upperPath, linePaint);

    // Lower eyelid arc
    final lowerPath = Path();
    lowerPath.moveTo(center.dx - eyeWidth, center.dy);
    lowerPath.quadraticBezierTo(
      center.dx,
      center.dy + eyeHeight * 1.8,
      center.dx + eyeWidth,
      center.dy,
    );
    canvas.drawPath(lowerPath, linePaint);

    // Iris circle (only visible when eye opens)
    if (openProgress > 0.25) {
      final irisFactor = ((openProgress - 0.25) / 0.75).clamp(0.0, 1.0);
      final irisRadius = eyeHeight * 0.85;

      final irisPaint = Paint()
        ..color = color.withValues(alpha: irisFactor)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      canvas.drawCircle(center, irisRadius, irisPaint);

      // Pupil (filled with neon accent center)
      final pRadius = irisRadius * 0.42 * pupilScale;
      final pupilPaint = Paint()
        ..color = color.withValues(alpha: irisFactor)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, pRadius, pupilPaint);

      // Mysterious tiny luminous core
      canvas.drawCircle(
        center,
        pRadius * 0.35,
        Paint()
          ..color = accentColor.withValues(alpha: irisFactor)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(_AnimatedEyePainter oldDelegate) =>
      oldDelegate.openProgress != openProgress ||
      oldDelegate.pupilScale != pupilScale ||
      oldDelegate.color != color ||
      oldDelegate.accentColor != accentColor;
}
