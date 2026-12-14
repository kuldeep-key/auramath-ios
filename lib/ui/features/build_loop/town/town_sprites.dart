import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

// ============================================================================
//  SPRITE REGISTRY — the single asset-injection point for the town.
//
//  There is NO real art yet: the town's tiles, props and buildings are drawn
//  as flat isometric shapes with an emoji/vector glyph on top. When Apoorv's
//  picture library lands (QST-10), drop the real sprites in HERE and nothing
//  else in the town needs to change:
//
//    1. add the image files under assets/town/ and to pubspec `assets:`,
//    2. give each TileArt / BuildingArt a `sprite` path below,
//    3. the town renderer will prefer the sprite over the placeholder glyph.
//
//  Until then every entry has `sprite: null` and renders the placeholder.
//  Do not scatter colours/emoji through the town components — keep them here.
// ============================================================================

/// The look of one ground tile.
class TileArt {
  const TileArt({required this.top, required this.side, this.glyph, this.sprite});

  /// The diamond's top face colour.
  final Color top;

  /// The thin left/right edge colour, for a little isometric depth.
  final Color side;

  /// An optional prop drawn centred on the tile (a tree, water sparkle).
  final String? glyph;

  /// Apoorv's sprite asset path; null → draw the placeholder. INJECTION POINT.
  final String? sprite;
}

/// The look of a building on a plot, by how far it is built.
class BuildingArt {
  const BuildingArt({
    required this.emptyGlyph,
    required this.builtGlyph,
    required this.plotTop,
    required this.plotSide,
    this.sprite,
  });

  /// Glyph on an empty plot (a sign / scaffolding) and a built one.
  final String emptyGlyph;
  final String builtGlyph;
  final Color plotTop;
  final Color plotSide;

  /// Apoorv's building sprite (built state); null → placeholder. INJECTION POINT.
  final String? sprite;
}

/// Ground tile kinds.
enum Ground { grass, path, water }

const _grass = TileArt(top: Color(0xFF8ED17A), side: Color(0xFF5FA24E));
const _grassTree = TileArt(
  top: Color(0xFF8ED17A),
  side: Color(0xFF5FA24E),
  glyph: '🌳',
);
const _path = TileArt(top: Color(0xFFE8D7A6), side: Color(0xFFCBB578));
const _water = TileArt(
  top: Color(0xFF7FC7E8),
  side: Color(0xFF4F9FC9),
  glyph: '💧',
);

TileArt tileArt(Ground g) => switch (g) {
  Ground.grass => _grass,
  Ground.path => _path,
  Ground.water => _water,
};

TileArt grassWithTree() => _grassTree;

/// Building art per job id (wall / plank / order). The built glyph is the
/// payoff the child sees when the job is done; a real sprite replaces it.
const _buildings = <String, BuildingArt>{
  'wall': BuildingArt(
    emptyGlyph: '🚧',
    builtGlyph: '🧱',
    plotTop: Color(0xFFD9C29A),
    plotSide: Color(0xFFB89C6C),
  ),
  'plank': BuildingArt(
    emptyGlyph: '🪚',
    builtGlyph: '🏠',
    plotTop: Color(0xFFD9C29A),
    plotSide: Color(0xFFB89C6C),
  ),
  'order': BuildingArt(
    emptyGlyph: '📦',
    builtGlyph: '🏪',
    plotTop: Color(0xFFD9C29A),
    plotSide: Color(0xFFB89C6C),
  ),
};

BuildingArt buildingArt(String jobId) =>
    _buildings[jobId] ??
    const BuildingArt(
      emptyGlyph: '🚧',
      builtGlyph: '🏠',
      plotTop: AuraColors.line,
      plotSide: AuraColors.barShade,
    );
