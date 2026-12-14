import 'package:flame/components.dart';

/// Isometric grid geometry for the town. A tile is a flat diamond [tileW]
/// wide and [tileH] tall; grid cell (col, row) maps to a world-space centre.
class Iso {
  const Iso({this.tileW = 72, this.tileH = 40});

  final double tileW;
  final double tileH;

  /// The world-space centre of cell (col, row).
  Vector2 centre(int col, int row) => Vector2(
    (col - row) * tileW / 2,
    (col + row) * tileH / 2,
  );

  /// The four corners of the diamond at [centre], clockwise from the top.
  List<Vector2> diamond(Vector2 centre) => [
    centre + Vector2(0, -tileH / 2),
    centre + Vector2(tileW / 2, 0),
    centre + Vector2(0, tileH / 2),
    centre + Vector2(-tileW / 2, 0),
  ];
}
