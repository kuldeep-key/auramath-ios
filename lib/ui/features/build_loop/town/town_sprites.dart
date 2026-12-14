// ============================================================================
//  SPRITE REGISTRY — the single asset-injection point for the town.
//
//  The town is DRAWN in code (see town_art.dart): shaded isometric tiles,
//  layered trees, little houses/shops with pitched roofs and soft shadows,
//  a pond and fenced foundations. Those drawn defaults are the real look.
//
//  When Apoorv's picture library (QST-10) lands, drop the real sprites in
//  HERE and nothing else in the town changes:
//    1. add the image files under assets/town/ and to pubspec `assets:`,
//    2. set the `sprite` path on the matching Ground / BuildingArt below,
//    3. the renderer prefers the sprite; otherwise it draws (town_art.dart).
//  The emoji on each entry is only a LAST-RESORT fallback (e.g. an unknown
//  job id), never the normal render.
// ============================================================================

/// Ground tile kinds. The drawing lives in TownArt; [groundSprite] is the
/// per-kind injection point (null → draw it).
enum Ground { grass, path, water }

/// Apoorv's tile sprite for a ground kind; null → TownArt draws it.
String? groundSprite(Ground g) => switch (g) {
  Ground.grass => null, // INJECTION POINT
  Ground.path => null, // INJECTION POINT
  Ground.water => null, // INJECTION POINT
};

/// How a building is drawn: a house or a (slightly bigger) shop.
enum BuildingKind { house, shop }

/// The look of a building on a plot.
class BuildingArt {
  const BuildingArt({
    required this.kind,
    required this.roof,
    required this.fallbackGlyph,
    this.sprite,
  });

  final BuildingKind kind;

  /// The pitched-roof colour (TownArt shades it light/dark).
  final int roof;

  /// Last-resort glyph if neither a sprite nor a drawer is available.
  final String fallbackGlyph;

  /// Apoorv's building sprite (built state); null → draw it. INJECTION POINT.
  final String? sprite;
}

// Roof colours mirror TownArt's palette (kept as ints so this file has no
// Flutter import; TownArt resolves them to Color).
const _red = 0xFFE2574C;
const _teal = 0xFF3FB5A6;
const _orange = 0xFFEE9F3E;

const _buildings = <String, BuildingArt>{
  'wall': BuildingArt(kind: BuildingKind.house, roof: _red, fallbackGlyph: '🏠'),
  'plank': BuildingArt(kind: BuildingKind.house, roof: _teal, fallbackGlyph: '🏠'),
  'order': BuildingArt(kind: BuildingKind.shop, roof: _orange, fallbackGlyph: '🏪'),
};

BuildingArt buildingArt(String jobId) =>
    _buildings[jobId] ??
    const BuildingArt(
      kind: BuildingKind.house,
      roof: _red,
      fallbackGlyph: '🏠',
    );
