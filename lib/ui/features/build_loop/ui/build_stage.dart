import 'dart:math' as math;
import 'dart:ui';

/// Where things stand while a build from the catalogue is being worked
/// out: the building's picture and the bar plate, in the space between the
/// top bar and the question panel. One answer for the camera (which frames
/// the building) and the screen (which lays the plate out), so they agree.
///
/// With room, the picture sits in the middle, as big as fits, and the
/// bar plate lies under it across the screen with its key showing. On a
/// short screen there is no room for both in a column, so they stand side
/// by side as the v5 demo has them: the plate small at the left, the
/// picture at the right.
class BuildStage {
  const BuildStage({
    required this.wide,
    required this.radius,
    required this.centre,
    required this.plateTop,
  });

  /// The roomy layout: picture in the middle, the wide plate under it.
  final bool wide;

  /// The picture's circle: its radius and its centre on the screen.
  final double radius;
  final Offset centre;

  /// Where the bar plate starts.
  final double plateTop;

  /// The wide plate's height.
  static const plateHeight = 132.0;
  static const _gap = 10.0;

  /// How much of the circle the building's picture fills (the rest is its
  /// lawn fading out).
  static const artFill = 1.85;

  static BuildStage of(Size size, double safeTop, double panelHeight) {
    final w = size.width, h = size.height;
    final top = safeTop + 10 + 52 + 12; // under the top bar
    // about how tall the panel is with an ordinary question
    final usual = math.min(340.0, h * 0.4);
    double radiusFor(double panel) => math.min(
      math.min(150.0, (w - 56) / 2),
      (h - panel - 12 - top - plateHeight - _gap) / 2,
    );
    // Which layout is settled by the screen, not by the moment: a taller
    // panel (a long question, a hint) makes the picture smaller for a
    // while, it never swaps the layout about.
    if (radiusFor(usual) >= 84) {
      final r = math.max(48.0, radiusFor(math.max(panelHeight, usual)));
      return BuildStage(
        wide: true,
        radius: r,
        centre: Offset(w / 2, top + r),
        plateTop: top + r * 2 + _gap,
      );
    }
    // short: the demo's own side-by-side
    final m = h - math.min(380.0, h * 0.62);
    final d = [122.0, (w - 32) / 2.4, (m - 82) / 2].reduce(math.min);
    return BuildStage(
      wide: false,
      radius: d,
      centre: Offset(w - 16 - d, safeTop + 24 + d),
      plateTop: safeTop + 74,
    );
  }

  bool sameAs(BuildStage o) =>
      wide == o.wide &&
      (radius - o.radius).abs() < 2 &&
      (centre - o.centre).distance < 2 &&
      (plateTop - o.plateTop).abs() < 2;
}
