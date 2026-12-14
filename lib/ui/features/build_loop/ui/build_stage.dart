import 'dart:math' as math;
import 'dart:ui';

/// Where things stand while a build from the catalogue is being worked
/// out, as the v5 demo has them: the bar plate at the left, the building's
/// picture at the right. One answer for the camera (which frames the
/// building) and the screen (which lays the plate out), so they agree.
///
/// The pair sits in the space between the top bar and the question panel,
/// a little above its middle, not pinned under the top bar with the room
/// left over below. A taller panel (a long question, a hint) leaves less
/// room, and the pair moves up with it.
class BuildStage {
  const BuildStage({
    required this.radius,
    required this.centre,
    required this.top,
    required this.bottom,
  });

  /// The picture's circle: its radius and its centre on the screen.
  final double radius;
  final Offset centre;

  /// The space the pair has, from under the top bar to over the panel.
  final double top, bottom;

  /// How much of the circle the building's picture fills (the rest is its
  /// lawn fading out).
  static const artFill = 1.62;

  static BuildStage of(Size size, double safeTop, double panelHeight) {
    final w = size.width, h = size.height;
    final top = safeTop + 10 + 52 + 8; // under the top bar
    // about how tall the panel is with an ordinary question, until it has
    // been measured
    final panel = math.max(panelHeight, math.min(340.0, h * 0.4));
    final bottom = math.max(top + 120, h - panel - 12);
    final free = bottom - top;
    final r = [122.0, (w - 32) / 2.4, free / 2].reduce(math.min);
    return BuildStage(
      radius: r,
      centre: Offset(w - 16 - r, top + r + (free - r * 2) * 0.45),
      top: top,
      bottom: bottom,
    );
  }

  bool sameAs(BuildStage o) =>
      (radius - o.radius).abs() < 2 && (centre - o.centre).distance < 2;
}
