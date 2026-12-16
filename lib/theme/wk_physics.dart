import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

/// Shared spring-physics configurations and helpers for tactile UI motion.
class WKPhysics {
  WKPhysics._();

  /// Fast, crisp spring for button presses and small UI snaps.
  static const SpringDescription snappySpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 24.0,
  );

  /// Expressive spring with subtle overshoot for reveals and selection pops.
  static const SpringDescription bouncySpring = SpringDescription(
    mass: 1.0,
    stiffness: 240.0,
    damping: 14.0,
  );

  /// Smooth, weighty spring for large cards and headlines.
  static const SpringDescription weightySpring = SpringDescription(
    mass: 1.2,
    stiffness: 200.0,
    damping: 15.0,
  );

  /// Drives [controller] to [target] using a real [SpringSimulation].
  static TickerFuture animateSpring(
    AnimationController controller, {
    required double target,
    double velocity = 0.0,
    SpringDescription spring = snappySpring,
  }) {
    final simulation = SpringSimulation(
      spring,
      controller.value,
      target,
      velocity,
    );
    return controller.animateWith(simulation);
  }
}

/// App-wide scroll behavior using spring-based bouncing physics.
class WKScrollBehavior extends MaterialScrollBehavior {
  const WKScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics();
  }
}
