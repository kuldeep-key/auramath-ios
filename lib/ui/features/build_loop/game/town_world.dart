import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';

import 'gfx.dart';
import 'house_sprite.dart';
import 'kit_art.dart';
import 'town_sprites.dart';
import 'tweens.dart';

// The town: Sunny Meadow, an isometric world you drag and pinch around.
// The land is the v5 demo's, tile for tile (the island, the river, the
// lane with its bridge, the plots, the regions and their signs); the look
// is Apoorv's town mock of 15 Dec: flat bright grass in the town and a
// soft haze over the land nobody has explored, two cream lanes meeting in
// a little square, bushes along them, clay trees, and his clay house on
// the mayor's plot.

/// The mayor's plot (the demo's `I`), in tiles.
const mayorPlot = (i: 11, j: 9);

// only the mayor's: the demo's two empty plots beside it took the ground
// and held nothing (Vishal, 31 Dec: take them away)
const _plots = [mayorPlot];

const double _homeZoom = 1.12;
const double minZoom = 0.6;
const double maxZoom = 2.6;

/// A region of the valley, with its sign.
class Region {
  const Region(this.id, this.name, this.ai, this.aj, [this.land]);
  final String id, name;

  /// The land of the catalogue this sign stands for (R1 to R3); null for
  /// one with nothing to build yet.
  final String? land;
  final int ai, aj;
}

const regions = [
  Region('meadow', 'Meadow Fields', 5, 12, 'R1'),
  Region('river', 'Riverbank', 24, 13, 'R2'),
  Region('fair', 'Fairground Field', 21, 20, 'R3'),
  Region('hill', 'Hilltop', 3, 3),
  Region('sea', 'Seaside', 16, 4),
];

double _hash(num e, num t) {
  final n = math.sin(e * 127.1 + t * 311.7) * 43758.5453;
  return n - n.floorToDouble();
}

double _wave(num e, num t) =>
    0.5 + 0.5 * math.sin(e * 0.31 + 1.3) * math.cos(t * 0.27 - 0.4);

double _island(int e, int t) {
  final n = e - t, r = e + t;
  return math.pow(n / 15, 2) + math.pow((r - 24) / 26, 2) - _hash(e, t) * 0.1;
}

bool _onIsland(int e, int t) => _island(e, t) <= 1;
bool _isBeach(int e, int t) => _island(e, t) > 0.86;
bool _inTown(int e, int t) => (e - t).abs() <= 4 && e + t >= 8 && e + t <= 33;
bool _isLane(int e, int t) =>
    (e == mayorPlot.i + 2 && t >= 1 && t <= 29) ||
    (t == _crossLane && e >= 1 && e <= 17);

/// One of the townsfolk or the animals: Apoorv's clay figures, cut from
/// his preview sheet. The sheet has a pose or two each and no frames, so
/// they are brought to life in code: a hop now and then, a second pose
/// (a hen pecking, a cow grazing), a stroll up and down a lane.
class Folk {
  const Folk(
    this.art,
    this.wx,
    this.wy, {
    this.alt,
    this.stroll = 0,
    this.phase = 0,
    this.rig,
    this.job,
  });

  /// Its picture, and the other pose it takes now and then.
  final String art;
  final String? alt;

  /// Where it stands, in world units; a stroller walks [stroll] units
  /// either way from there, along the lane.
  final double wx, wy, stroll, phase;

  /// A walker's legs, in its picture (see [FigureRig]).
  final FigureRig? rig;

  /// The job this person asks for: its bubble sits over their head.
  final String? job;

  /// A person (not a hen or a cow): people walk and stand, they do not hop.
  bool get person => art.startsWith('n-folk');

  /// A cow: too heavy to hop.
  bool get cow => art.startsWith('n-cow');

  // A walk, in world units and seconds. A unit is about nine px, and a
  // figure about twenty-three tall: a calm stroll, a short step, a moment
  // to get going and to slow, a rest at each end with a turn in it.
  static const _pace = 1.45, _step = 1.0;
  static const _gather = 0.55, _rest = 2.8, _turn = 0.4;

  /// Where it is at time [t], and how it holds itself:
  /// - [face]: 1 as drawn, -1 turned round, between the two while turning;
  /// - [tilt]: its lean, in radians, about its feet;
  /// - [stride]: where the legs are in a step, 1 (as drawn) to -1 (the
  ///   other leg forward); null for a figure whose legs do not move;
  /// - [art] the pose it mostly shows; [other], faded in by [mix] (0 to 1),
  ///   the pose it is turning into or out of, so a change of pose is a
  ///   cross-fade, never a jump.
  ({
    double wx,
    double wy,
    double lift,
    double face,
    double tilt,
    double? stride,
    String art,
    String? other,
    double mix,
  })
  at(double t) {
    if (stroll > 0) return _walk(t);
    if (person) {
      // standing: a slow sway, stronger while it waves, and both feet on
      // the ground
      final wave = math.max(0.0, math.sin(t * 0.4 + phase));
      return (
        wx: wx,
        wy: wy,
        lift: 0,
        face: 1,
        tilt: math.sin(t * 2.2 + phase) * (0.012 + 0.03 * wave),
        stride: null,
        art: art,
        other: null,
        mix: 0.0,
      );
    }
    // the second pose (a hen pecking, a cow grazing) comes and goes in
    // about half a second each way
    final s = math.sin(t * 0.45 + phase * 1.7);
    final x = alt == null ? 0.0 : ((s - 0.25) / 0.2).clamp(0.0, 1.0);
    final mix = x * x * (3 - 2 * x);
    if (cow) {
      // a cow is heavy: no hop, only a slow sway as it breathes and chews.
      // Its head goes down to the grass and up again quickly: a long
      // cross-fade showed two cows at once
      final y = alt == null ? 0.0 : ((s - 0.25) / 0.09).clamp(0.0, 1.0);
      final mix = y * y * (3 - 2 * y);
      return (
        wx: wx,
        wy: wy,
        lift: 0.0,
        face: 1,
        tilt: math.sin(t * 0.9 + phase) * 0.018,
        stride: null,
        art: mix > 0.5 ? alt! : art,
        other: mix > 0.5 ? art : alt,
        mix: mix > 0.5 ? 1 - mix : mix,
      );
    }
    // a hen: a hop now and then, only when it is not pecking
    final hop = math.pow(math.max(0.0, math.sin(t * 1.1 + phase)), 10) * 2.6;
    return (
      wx: wx,
      wy: wy,
      lift: hop.toDouble() * (1 - mix),
      face: 1,
      tilt: 0,
      stride: null,
      art: mix > 0.5 ? alt! : art,
      other: mix > 0.5 ? art : alt,
      mix: mix > 0.5 ? 1 - mix : mix,
    );
  }

  /// Up the lane and back: it gets going, walks at one pace, slows, stands
  /// a moment, turns round, and walks back. The legs follow the ground
  /// covered, not the clock, so a foot never slides.
  ({
    double wx,
    double wy,
    double lift,
    double face,
    double tilt,
    double? stride,
    String art,
    String? other,
    double mix,
  })
  _walk(double t) {
    final length = stroll * 2;
    final walk = length / _pace + _gather;
    final leg = walk + _rest;
    final u = (t + phase) % (leg * 2);
    final back = u >= leg;
    final tau = back ? u - leg : u;
    final dir = back ? -1.0 : 1.0;
    // how far along, and how much of its pace it has (0..1)
    double d, k;
    if (tau >= walk) {
      d = length;
      k = 0;
    } else if (tau < _gather) {
      d = _pace * tau * tau / (2 * _gather);
      k = tau / _gather;
    } else if (tau > walk - _gather) {
      final e = walk - tau;
      d = length - _pace * e * e / (2 * _gather);
      k = e / _gather;
    } else {
      d = _pace * (tau - _gather / 2);
      k = 1;
    }
    var face = dir;
    if (tau >= walk) {
      // standing at the end: it turns round part-way through the rest
      final p = ((tau - walk - (_rest - _turn) / 2) / _turn).clamp(0.0, 1.0);
      face = dir * math.cos(math.pi * p);
    }
    // one step for every [_step] of ground; the body is highest as the
    // legs pass, and rocks once for every two steps
    final swing = math.pi * d / _step;
    final c = math.cos(swing);
    return (
      wx: wx + dir * (d - stroll),
      wy: wy,
      lift: (1 - c * c) * 0.55 * k,
      face: face,
      tilt: math.sin(swing) * 0.03 * k,
      // standing, the feet are close together
      stride: c * k + 0.15 * (1 - k),
      art: art,
      other: null,
      mix: 0.0,
    );
  }
}

/// The walking figure's legs (`n-folk-c`, 49 by 92): the hip line under
/// the shirt, the gap between the legs, a hip for each, and a swing that
/// takes each foot to where the other is drawn.
const _strider = FigureRig(
  hip: 62 / 92,
  split: 26 / 49,
  farHip: Offset(20 / 49, 63 / 92),
  nearHip: Offset(29 / 49, 63 / 92),
  swing: 0.95,
  lift: 2.5 / 92,
  // the hand hangs below the hip line and must not swing with a leg
  still: Rect.fromLTRB(25 / 49, 62 / 92, 37 / 49, 69 / 92),
);

final _folkShade = Paint()..color = const Color(0x30243A16);

const folk = [
  Folk('n-folk-b', 52.6, 53.4, phase: 0.4, job: 'bakery'),
  Folk('n-folk-c', 34.0, 49.9, stroll: 9, rig: _strider),
  Folk('n-hen-a', 37.4, 56.6, alt: 'n-hen-c', phase: 1.2),
  Folk('n-hen-b', 40.6, 58.8, alt: 'n-hen-c', phase: 3.1),
  Folk('n-hen-c', 36.6, 60.4, alt: 'n-hen-a', phase: 4.6),
  Folk('n-cow-a', 58.6, 37.6, alt: 'n-cow-b', phase: 0.9),
  Folk('n-cow-b', 60.4, 43.4, alt: 'n-cow-a', phase: 2.8),
];

/// Every picture the townsfolk and the animals need.
final folkArt = {
  for (final f in folk) ...[f.art, if (f.alt != null) f.alt!],
};

/// A vegetable bed at each stage of the crop (Apoorv's clay beds), one to
/// a tile of the patch.
const cropArt = ['n-crop-1', 'n-crop-2', 'n-crop-3'];

/// The mayor, who comes to the door when the house is finished.
const mayorArt = 'n-folk-a';

/// The row the second lane runs along: one clear of the mayor's plot, so
/// the house has a front garden and the square is not on its doorstep.
const _crossLane = 12;

/// Where the river runs, in world px down the screen (it is a soft band,
/// a little wider than its tiles).
bool _inRiver(double wx, double wy) {
  final y = (wx + wy) * 4;
  return y > 468 && y < 540;
}

/// The lake on the far side of the river: a smooth oval, a little wider
/// than its tiles.
const _lake = Rect.fromLTWH(172, 581, 232, 150);
bool _inLake(double wx, double wy) {
  final p = iso(wx, wy);
  final dx = (p.dx - _lake.center.dx) / (_lake.width / 2 + 16);
  final dy = (p.dy - _lake.center.dy) / (_lake.height / 2 + 16);
  return dx * dx + dy * dy < 1;
}

/// The garden round a plot: what stands where, in units from the plot's
/// back corner (the plot itself is 8 by 8, and the row in front of it is
/// kept clear for this).
const _garden = [
  ('bush-a', 1.4, -1.4),
  ('bush-c', 4.4, -1.8),
  ('bed-b', 7.2, -1.6),
  ('bush-a', -1.2, 1.6),
  ('bush-b', -1.8, 4.6),
  ('bed-a', -1.6, 7.4),
  ('flowers-b', 7.9, 3.0),
  ('flowers-a', 2.6, 9.2),
  ('bed-a', 5.0, 10.4),
  ('bush-a', 7.9, 6.6),
  ('flowers-b', 7.4, 9.2),
];
bool _isRiver(int e, int t) => e + t == 30 || e + t == 31;
bool _isFarBank(int e, int t) => e + t >= 34 && (e - t).abs() <= 6;
bool _isLake(int e, int t) =>
    math.pow(e - t - 9, 2) / 9 + math.pow(e + t - 39, 2) / 16 <= 1;
bool _isPlot(int e, int t) =>
    _plots.any((n) => e >= n.i && e < n.i + 2 && t >= n.j && t < n.j + 2);
bool _nearPlot(int e, int t) => _plots.any(
  (n) => e >= n.i - 1 && e <= n.i + 2 && t >= n.j - 1 && t <= n.j + 2,
);

/// A building the child has put on the map.
class Placed {
  Placed(this.id, this.art, this.i, this.j, this.w, this.h);
  final String id, art;
  final int i, j, w, h;
  int stage = 0;
  bool done = false;

  /// How many pieces it takes in all (for the "2 of 4" on a build left
  /// part-way).
  int pieces = 0;

  /// The sprite showing now, and its vertical squash (the little bounce).
  String sprite = '';
  double scaleY = 1;
  bool visible = true;

  /// The crop on a build that grows one (the vegetable patch), once it is
  /// finished: 0 just planted, 1 in leaf, 2 ready to pick. Null on a
  /// build with no crop.
  double? crop;

  /// How many times it has been picked.
  int picked = 0;

  /// 0..1 while it is being picked: the full beds go, new sprouts come.
  double pick = 0;

  /// 0..1 as the beds first take the place of the finished picture.
  double beds = 1;

  /// How big it has been made (the demo's Make it bigger): 1 to 3.
  int size = 1;

  /// 0..1 as it grows to its new size.
  double grow = 1;

  bool get ready => done && (crop ?? 0) >= 2;

  Offset get origin => iso(i * 4.0, j * 4.0);
  double get z => iso((i + w) * 4.0, (j + h) * 4.0).dy;
}

class _Prop {
  _Prop(this.wx, this.wy, this.kind, this.inTown);
  final double wx, wy;
  final String kind;
  final bool inTown;
  bool visible = true;
  bool gone = false;

  /// 1 as it stands; down to 0 as it is cleared away.
  double fade = 1;
  late final Offset at = iso(wx, wy);
  late final (int, int) tile = ((wx / 4).floor(), (wy / 4).floor());
}

/// The little building-site show on a plot: a stack of planks, a pile of
/// bricks, a hammer swinging, a plank walking in, puffs of dust.
class _Construction {
  _Construction(this.i, this.j, this.w, this.h);
  final int i, j, w, h;
  double t = 0, last = 0;

  /// 0..1: it fades in when the work starts and out when it stops.
  double fade = 0;
  bool leaving = false;

  /// Asked for by the story (a "shall we build it?" moment), on top of
  /// what a build left part-way shows by itself.
  bool asked = false;

  String get key => '$i,$j,$w,$h';
  final puffs = <List<double>>[]; // x, y, age
  double get z => iso((i + w) * 4.0, (j + h) * 4.0).dy + 1;
}

class TownWorld {
  TownWorld(this.sprites, this.tweens) {
    _build();
  }

  final TownSprites sprites;
  final Tweens tweens;
  final kit = KitArt();

  // ── camera: screen = world * scale + (x, y) ──
  double x = 0, y = 0, scale = _homeZoom;
  Size screen = const Size(393, 852);

  bool visible = true;
  double alpha = 1;

  // gesture state
  bool paused = false; // a camera move is playing
  bool dragEnabled = true;
  bool zoomable = true;
  Offset _velocity = Offset.zero;
  bool _dragging = false;
  VoidCallback? onDragStart;

  // ── scene ──
  late final ui.Picture _ground;
  final List<_Prop> _props = [];
  bool _dressed = false;
  final List<Placed> placed = [];

  /// Today's jobs, a pin over each one's place (the demo's job pins).
  List<({String id, String icon, Offset at})> jobPins = const [];
  bool jobPinsVisible = false;
  final _pinText = <String, TextPainter>{};

  /// Where a job's pin stands, in world coordinates: over the head of the
  /// person who asks for it, when they are on the map (the product owner
  /// overruled doc 6's "a bubble belongs to a tile"), else at its place.
  Offset jobPlace(String id) {
    // ponytail: the asker stands still, so the pin is fixed; a walking
    // asker would need the pin moved each frame
    final who = folk.where((f) => f.job == id && f.stroll == 0).firstOrNull;
    if (who != null) {
      return sprites.bounds(who.art, iso(who.wx, who.wy), 0.5).topCenter;
    }
    final a = (mayorPlot.i + 2) * 4.0, b = _crossLane * 4.0;
    final square = iso(a + 2, b + 2);
    return switch (id) {
      'post' => plotCenter + const Offset(-26, -40),
      'bakery' => square + const Offset(-60, 6),
      'market' => square + const Offset(-20, 34),
      'station' => square + const Offset(40, 46),
      'lane' => iso(a + 2, b - 14),
      'queue' => square + const Offset(-90, 40),
      _ => square,
    };
  }

  /// Over the middle of [p]'s whole footprint, at the top of its art:
  /// where a pin about the building stands (doc 6).
  Offset over(Placed p) {
    final mid = iso((p.i + p.w / 2) * 4, (p.j + p.h / 2) * 4);
    final top = sprites.bounds(p.sprite, p.origin, 0.5).top;
    return Offset(mid.dx, math.min(mid.dy, top + 24));
  }

  /// The job whose pin is under screen point [p], if any.
  String? jobPinAt(Offset p) {
    if (!jobPinsVisible) return null;
    final w = toWorld(p);
    for (final pin in jobPins) {
      final r = Rect.fromCenter(
        center: pin.at + const Offset(0, -22),
        width: 40,
        height: 48,
      );
      if (_labelRect(r, pin.at).contains(w)) return pin.id;
    }
    return null;
  }

  void _renderPins(Canvas canvas) {
    for (final (k, pin) in jobPins.indexed) {
      _atLabelSize(canvas, pin.at, () {
        final c = pin.at + Offset(0, -24 + math.sin(_t * 2.4 + k) * 3);
        canvas.drawCircle(
          c + const Offset(0, 2.5),
          16,
          flat(const Color(0xFFC98A2E)),
        );
        canvas.drawPath(
          roundPoly([
            c + const Offset(-6, 12),
            c + const Offset(6, 12),
            c + const Offset(0, 22),
          ], 2),
          flat(const Color(0xFFF4C04E)),
        );
        canvas.drawCircle(c, 16, flat(const Color(0xFFF4C04E)));
        canvas.drawCircle(
          c,
          16,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = TownColors.white.withValues(alpha: 0.9),
        );
        final t = _pinText[pin.icon] ??= TextPainter(
          text: TextSpan(text: pin.icon, style: const TextStyle(fontSize: 16)),
          textDirection: TextDirection.ltr,
        )..layout();
        t.paint(canvas, c - Offset(t.width / 2, t.height / 2));
      });
    }
  }

  /// The roads the child has drawn, by tile.
  final roads = <(int, int)>{};

  /// Why a road can't go on tile (i, j); null when it can.
  String? roadProblem(int i, int j) {
    if (!_onIsland(i, j) || _isRiver(i, j) || _isLake(i, j)) {
      return 'Roads can’t go on water.';
    }
    if (_isBeach(i, j)) return 'Roads can’t go on the sand.';
    if (_isPlot(i, j) ||
        placed.any(
          (t) => i >= t.i && i < t.i + t.w && j >= t.j && j < t.j + t.h,
        )) {
      return 'There’s a building there.';
    }
    if (_isLane(i, j)) return 'There’s a lane there already.';
    return null;
  }

  /// Whether every road joined to [tiles] reaches a lane: side by side
  /// with one, or through other roads that are. A road has to go
  /// somewhere; one end touching is enough.
  bool roadsJoined(Set<(int, int)> tiles) {
    const sides = [(1, 0), (-1, 0), (0, 1), (0, -1)];
    final seen = <(int, int)>{};
    for (final start in tiles) {
      if (seen.contains(start) || !roads.contains(start)) continue;
      // one road: every tile joined to this one
      final group = <(int, int)>[start];
      seen.add(start);
      var joined = false;
      for (var k = 0; k < group.length; k++) {
        final (i, j) = group[k];
        for (final (di, dj) in sides) {
          final n = (i + di, j + dj);
          if (_isLane(n.$1, n.$2)) joined = true;
          if (roads.contains(n) && seen.add(n)) group.add(n);
        }
      }
      if (!joined) return false;
    }
    return true;
  }

  void _renderRoads(Canvas canvas) {
    if (roads.isEmpty) return;
    final fill = flat(TownColors.path);
    for (final (i, j) in roads) {
      final a0 = i * 4.0 - 0.15, b0 = j * 4.0 - 0.15;
      final a1 = a0 + 4.3, b1 = b0 + 4.3;
      canvas.drawPath(
        roundPoly([iso(a0, b0), iso(a1, b0), iso(a1, b1), iso(a0, b1)], 2),
        fill,
      );
    }
  }

  final List<_Construction> _sites = [];
  HouseSpec? _houseSpec;

  // the house's picture now, the one it is changing from, and how far the
  // change has got (0..1): a stage is never swapped in at a stroke
  String? _art, _artWas;
  double _artMix = 1;
  bool _artSet = false;
  bool _houseShown = false;
  bool _ghostSite = false;
  double ghostDy = 0, ghostAlpha = 1;
  bool houseVisible = true;

  /// Crops grow on the game's own clock, so only while the town is open
  /// and in front: a stage takes this long. The flow stops them at night.
  double cropStageSeconds = 60;
  bool cropsGrow = true;

  bool glowOn = false;
  double _glowA = 0, _bubbleA = 0;
  bool _bubbleOn = false;
  TextPainter? _bubbleText;
  double _t = 0;

  bool badgesVisible = true;

  /// Whether the sign over a build left part-way says how far along it
  /// is ("2/4"). Off for a grown-up looking in: there the sign is only
  /// the hammer, as nothing in the Family area counts or scores (PAR-03).
  bool tagCounts = false;
  bool fogVisible = true;
  final _clouds = <List<double>>[]; // x, y, size
  late final List<_Badge> _badges = [for (final r in regions) _Badge(r)];

  /// The signs of [lands] say they are open; each changes slowly, unless
  /// the town is only now being shown.
  void openSigns(Set<String> lands, {bool animate = true}) {
    for (final b in _badges) {
      b.open = lands.contains(b.region.land);
      if (!animate) b.opened = b.open ? 1 : 0;
      // an open land is the town's to build on: its trees go, and its
      // ground takes buildings (Hard, 30 Dec: the Riverbank opened, but
      // nothing could stand there)
      if (b.open) clearWild(landTiles(b.region), fade: animate);
    }
  }

  /// The ground an open land gives the town round its sign: on the island,
  /// off the water and the sand, and never on the sign itself.
  static List<(int, int)> landTiles(Region r) => [
    for (var a = r.ai - 4; a <= r.ai + 4; a++)
      for (var b = r.aj - 4; b <= r.aj + 4; b++)
        if (_onIsland(a, b) &&
            !_isBeach(a, b) &&
            !_isRiver(a, b) &&
            !_isLake(a, b) &&
            !((r.ai - a).abs() <= 1 && (r.aj - b).abs() <= 1))
          (a, b),
  ];

  /// The top of the helper card on screen, so signs fade under it.
  double? helperTop;

  // celebrate
  double? _celebrateT;

  // calm disc under a building being built
  Placed? _calm;
  double _calmT = 0; // 0: the whole town; 1: only the build, on a calm lawn

  // placing a building: the ghost under the finger
  PlacingGhost? placing;

  // ── build the static picture ──

  void _build() {
    final tiles = <(int, int)>[];
    for (var e = -8; e <= 34; e++) {
      for (var t = -8; t <= 34; t++) {
        if (_onIsland(e, t)) tiles.add((e, t));
      }
    }
    // a stable sort by depth, as the demo's: ties keep (i, then j) order,
    // which the seeded scatter below depends on
    tiles.sort((a, b) {
      final d = (a.$1 + a.$2).compareTo(b.$1 + b.$2);
      return d != 0 ? d : a.$1.compareTo(b.$1);
    });

    final rec = ui.PictureRecorder();
    final g = Canvas(rec);
    for (final (e, n) in tiles) {
      _tile(g, e, n, _isBeach(e, n) ? TownColors.sand : TownColors.grass, 1);
    }
    // everything else on the ground stays on the land
    g.save();
    g.clipPath(_outline(tiles));
    _water(g);
    _lanes(g);
    _haze(g);
    g.restore();
    _ground = rec.endRecording();

    _scatter(tiles);

    for (final r in regions) {
      for (var t = 0; t < 2; t++) {
        final p = iso(
          r.ai * 4 + 2 + (t == 1 ? 9 : -9),
          r.aj * 4 + 2 + (t == 1 ? -7 : 8),
        );
        _clouds.add([p.dx, p.dy - 40, 0.9 + _hash(r.ai, t) * 0.4]);
      }
    }
  }

  void _tile(Canvas g, int ti, int tj, Color c, double alpha) {
    final a = ti * 4.0, o = tj * 4.0;
    const s = 0.04;
    g.drawPath(
      poly([
        iso(a - s, o - s),
        iso(a + 4 + s, o - s),
        iso(a + 4 + s, o + 4 + s),
        iso(a - s, o + 4 + s),
      ]),
      flat(c, alpha),
    );
  }

  /// The edge of the land: the outline of all its tiles, as one path.
  Path _outline(List<(int, int)> tiles) {
    final land = {for (final (e, t) in tiles) (e, t)};
    final next = <(int, int), List<(int, int)>>{};
    void edge((int, int) a, (int, int) b) => (next[a] ??= []).add(b);
    for (final (e, t) in tiles) {
      if (!land.contains((e, t - 1))) edge((e, t), (e + 1, t));
      if (!land.contains((e + 1, t))) edge((e + 1, t), (e + 1, t + 1));
      if (!land.contains((e, t + 1))) edge((e + 1, t + 1), (e, t + 1));
      if (!land.contains((e - 1, t))) edge((e, t + 1), (e, t));
    }
    final path = Path();
    while (next.isNotEmpty) {
      final start = next.keys.first;
      var at = start;
      final pts = <Offset>[];
      while (true) {
        final out = next[at];
        if (out == null) break;
        final to = out.removeLast();
        if (out.isEmpty) next.remove(at);
        pts.add(iso(at.$1 * 4.0, at.$2 * 4.0));
        at = to;
        if (at == start) break;
      }
      path.addPolygon(pts, true);
    }
    return path;
  }

  /// The river, a soft band across the valley with a sandy bank, and the
  /// lake on its far side.
  void _water(Canvas g) {
    Path band(double top, double bottom) {
      const from = -640.0, to = 640.0;
      final p = Path()..moveTo(from, top + 5 * math.sin(from / 46));
      for (var x = from; x <= to; x += 12) {
        p.lineTo(x, top + 5 * math.sin(x / 46));
      }
      for (var x = to; x >= from; x -= 12) {
        p.lineTo(x, bottom + 5 * math.sin(x / 58 + 1.3));
      }
      return p..close();
    }

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = TownColors.shore;
    g.drawPath(band(477, 531), flat(TownColors.sand));
    final river = band(484, 524);
    g.drawPath(river, flat(TownColors.water));
    g.drawPath(river, edge);
    g.drawOval(_lake.inflate(7), flat(TownColors.sand));
    g.drawOval(_lake, flat(TownColors.water));
    g.drawOval(_lake.deflate(1), edge);
  }

  /// The two lanes, the little square where they cross, and the bridge
  /// that takes one of them over the river.
  void _lanes(Canvas g) {
    final a = (mayorPlot.i + 2) * 4.0, b = _crossLane * 4.0;
    final lane = flat(TownColors.path);
    Path run(double a0, double b0, double a1, double b1, [double r = 7]) =>
        roundPoly([iso(a0, b0), iso(a1, b0), iso(a1, b1), iso(a0, b1)], r);
    g.drawPath(run(a + 0.4, 5, a + 3.6, 66), lane);
    g.drawPath(run(a + 0.4, 78, a + 3.6, 116), lane);
    g.drawPath(run(5, b + 0.4, 71, b + 3.6), lane);
    g.drawPath(run(a - 1.8, b - 1.8, a + 5.8, b + 5.8, 14), lane);
    g.drawPath(run(a + 0.1, 64.6, a + 3.9, 79.4, 3), flat(TownColors.woodDk));
    g.drawPath(run(a + 0.3, 64.9, a + 3.7, 79.1, 3), flat(TownColors.wood));
    for (var e = 65.8; e < 79; e += 1.6) {
      g.drawPath(
        run(a + 0.3, e, a + 3.7, e + 0.26, 0),
        flat(TownColors.woodDk, 0.55),
      );
    }
  }

  /// A plot waiting for a house: a paler lawn with a peg at each corner.
  void _plotMark(Canvas g, int i, int j, double alpha) {
    if (alpha <= 0) return;
    final a = i * 4.0, b = j * 4.0;
    final corners = [
      iso(a + 0.5, b + 0.5),
      iso(a + 7.5, b + 0.5),
      iso(a + 7.5, b + 7.5),
      iso(a + 0.5, b + 7.5),
    ];
    g.drawPath(roundPoly(corners, 4), flat(TownColors.lawn, alpha));
    for (final p in corners) {
      g.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(p.dx - 1.1, p.dy - 6.5, 2.2, 7),
          const Radius.circular(1.1),
        ),
        flat(TownColors.woodDk, alpha),
      );
    }
  }

  /// The haze over the land nobody has explored: clear over the town,
  /// soft at its edge, even beyond.
  void _haze(Canvas g) {
    // A wide, slow edge: on a tablet, or zoomed right out, the whole of it
    // is on screen, and a narrow one reads as a bright box on the land.
    const town = Rect.fromLTRB(-300, 30, 300, 664);
    const soft = 170.0, far = 1600.0;
    final full = TownColors.haze.withValues(alpha: 0.66);
    final none = TownColors.haze.withValues(alpha: 0);
    final inner = town.deflate(soft);
    // it eases out to nothing, so no line shows where it ends
    final ease = [
      full,
      TownColors.haze.withValues(alpha: 0.34),
      TownColors.haze.withValues(alpha: 0.1),
      none,
    ];
    const stops = [0.0, 0.42, 0.74, 1.0];
    // (no smoothing of the pieces' edges: they meet exactly, and a
    // smoothed edge shows as a faint line where two of them touch)
    void side(Rect r, Offset from, Offset to) => g.drawRect(
      r,
      Paint()
        ..isAntiAlias = false
        ..shader = ui.Gradient.linear(from, to, ease, stops),
    );
    void corner(Rect r, Offset at) => g.drawRect(
      r,
      Paint()
        ..isAntiAlias = false
        ..shader = ui.Gradient.radial(at, soft, ease.reversed.toList(), [
          for (final s in stops.reversed) 1 - s,
        ]),
    );
    side(
      Rect.fromLTRB(inner.left, -far, inner.right, inner.top),
      Offset(0, town.top),
      Offset(0, inner.top),
    );
    side(
      Rect.fromLTRB(inner.left, inner.bottom, inner.right, far),
      Offset(0, town.bottom),
      Offset(0, inner.bottom),
    );
    side(
      Rect.fromLTRB(-far, inner.top, inner.left, inner.bottom),
      Offset(town.left, 0),
      Offset(inner.left, 0),
    );
    side(
      Rect.fromLTRB(inner.right, inner.top, far, inner.bottom),
      Offset(town.right, 0),
      Offset(inner.right, 0),
    );
    corner(Rect.fromLTRB(-far, -far, inner.left, inner.top), inner.topLeft);
    corner(Rect.fromLTRB(inner.right, -far, far, inner.top), inner.topRight);
    corner(
      Rect.fromLTRB(-far, inner.bottom, inner.left, far),
      inner.bottomLeft,
    );
    corner(
      Rect.fromLTRB(inner.right, inner.bottom, far, far),
      inner.bottomRight,
    );
  }

  /// Where the scenery goes: a few flowers, stepping stones, beds and
  /// bushes about the town and woods out in the haze; a row of bushes
  /// along each lane; the square's tree and lamps; the plots' gardens.
  void _scatter(List<(int, int)> tiles) {
    final u = Lcg(3);
    String one(List<String> of) => of[(u.next() * of.length).floor()];
    const trees = ['tree-a', 'tree-b', 'tree-c'];
    const bushes = ['bush-a', 'bush-b', 'bush-c'];
    for (final (e, t) in tiles) {
      if (_isLane(e, t) ||
          _isLake(e, t) ||
          _isFarBank(e, t) ||
          _isBeach(e, t) ||
          _isPlot(e, t) ||
          _nearPlot(e, t)) {
        continue;
      }
      final town = _inTown(e, t);
      final wood = _wave(e * 1.3, t * 0.9) > 0.6;
      final px = e * 4 + 0.8 + u.next() * 2.4;
      final py = t * 4 + 0.8 + u.next() * 2.4;
      final roll = u.next();
      String? kind;
      if (town) {
        kind = roll < 0.10
            ? one(const ['flowers-a', 'flowers-b'])
            // stepping stones read as eggs dropped on the grass (Vishal,
            // 31 Dec): a tuft of grass there instead
            : roll < 0.16
            ? 'grass-b'
            : roll < 0.21
            ? one(bushes)
            : roll < 0.24
            ? one(const ['bed-a', 'bed-b'])
            : roll < 0.265
            ? one(const ['tree-a', 'tree-c'])
            : null;
      } else if (roll < (wood ? 0.5 : 0.04)) {
        kind = u.next() < 0.75 ? one(trees) : one(bushes);
      }
      if (kind != null && !_inRiver(px, py) && !_inLake(px, py)) {
        _props.add(_Prop(px, py, kind, town));
      }
    }

    final a = (mayorPlot.i + 2) * 4.0, b = _crossLane * 4.0;
    void hedge(double x, double y) {
      final e = (x / 4).floor(), t = (y / 4).floor();
      if (!_onIsland(e, t) ||
          !_inTown(e, t) ||
          _isBeach(e, t) ||
          _nearPlot(e, t) ||
          _inRiver(x, y) ||
          ((x - a - 2).abs() < 7 && (y - b - 2).abs() < 7)) {
        return;
      }
      _props.add(_Prop(x, y, one(const ['bush-a', 'bush-a', 'bush-b']), true));
    }

    for (var v = 6.0; v <= 112; v += 4) {
      hedge(a - 0.9, v);
      hedge(a + 4.9, v);
      hedge(v, b - 0.9);
      hedge(v, b + 4.9);
    }
    // the square: a tree in a flower bed, and a lamp at three corners
    // (the fourth would stand in front of the mayor's door)
    _props
      ..add(_Prop(a + 2, b + 2, 'bed-a', true))
      ..add(_Prop(a + 2.05, b + 2.05, 'tree-c', true));
    for (final (x, y) in [
      (a + 5.2, b - 1.2),
      (a - 1.2, b + 5.2),
      (a + 5.2, b + 5.2),
    ]) {
      _props.add(_Prop(x, y, 'lamp', true));
    }
    for (final p in _plots) {
      for (final (kind, x, y) in _garden) {
        _props.add(_Prop(p.i * 4 + x, p.j * 4 + y, kind, true));
      }
    }
    // the cows' grass: long tufts round where each one grazes
    for (final f in folk.where((f) => f.cow)) {
      for (var k = 0; k < 9; k++) {
        final a = k * 2.4 + f.phase, r = 2.4 + (k % 3) * 1.4;
        final x = f.wx + math.cos(a) * r * 1.3, y = f.wy + math.sin(a) * r;
        final e = (x / 4).floor(), t = (y / 4).floor();
        if (_isLane(e, t) || !_onIsland(e, t) || _inRiver(x, y)) continue;
        _props.add(_Prop(x, y, k.isEven ? 'grass-a' : 'grass-b', true));
      }
    }

    _props.sort((a, b) => (a.wx + a.wy).compareTo(b.wx + b.wy));
    _growth
      ..clear()
      ..addAll([
        for (final p in _props)
          if (!p.inTown) p.tile,
      ]);
  }

  /// The wild tiles with trees or bushes on them.
  final _growth = <(int, int)>{};

  /// Puts the scenery out, once the house's art has loaded with it.
  void dressKit() => _dressed = true;

  // ── geometry ──

  /// Signs, labels and the speech bubble are things to read, not scenery:
  /// they stay the size they are at the town's usual zoom however far in
  /// or out the map is, standing on the same spot ([anchor]).
  double get _labelScale => _homeZoom / scale;

  void _atLabelSize(Canvas canvas, Offset anchor, VoidCallback draw) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.scale(_labelScale);
    canvas.translate(-anchor.dx, -anchor.dy);
    draw();
    canvas.restore();
  }

  Rect _labelRect(Rect r, Offset anchor) {
    final k = _labelScale;
    return Rect.fromLTRB(
      anchor.dx + (r.left - anchor.dx) * k,
      anchor.dy + (r.top - anchor.dy) * k,
      anchor.dx + (r.right - anchor.dx) * k,
      anchor.dy + (r.bottom - anchor.dy) * k,
    );
  }

  /// Where the speech bubble's tip points: just over the plot.
  Offset get _bubbleTip => plotCenter + const Offset(0, -81);

  Offset get plotCenter => iso(mayorPlot.i * 4 + 4, mayorPlot.j * 4 + 4);

  Offset toScreen(Offset world) =>
      Offset(world.dx * scale + x, world.dy * scale + y);
  Offset toWorld(Offset s) => Offset((s.dx - x) / scale, (s.dy - y) / scale);

  ({int i, int j}) tileAt(Offset screenPoint) {
    final n = toWorld(screenPoint);
    final r = n.dx / 8, i = n.dy / 4;
    return (i: ((r + i) / 2 / 4).floor(), j: ((i - r) / 2 / 4).floor());
  }

  /// The wild ground round the town the child has cleared of its trees
  /// (with one of Benny's questions): buildings may stand there too.
  final cleared = <(int, int)>{};

  /// Ground just outside the town, trees and bushes on it: it can be
  /// cleared to build on, so the town never simply runs out of room.
  bool _wild(int a, int b) =>
      _onIsland(a, b) &&
      !_inTown(a, b) &&
      // a ring two tiles wide round the town, not out in the haze
      (a - b).abs() <= 6 &&
      a + b >= 6 &&
      a + b <= 35 &&
      // never over a land's sign
      !regions.any((r) => (r.ai - a).abs() <= 1 && (r.aj - b).abs() <= 1) &&
      !_isBeach(a, b) &&
      !_isLane(a, b) &&
      !_isRiver(a, b) &&
      !_isLake(a, b);

  /// Town ground, cleared ground, or bare grass in the ring round it (only
  /// trees stand in the way, and only they need clearing).
  bool _buildable(int a, int b) =>
      _inTown(a, b) ||
      cleared.contains((a, b)) ||
      (_wild(a, b) && !_growth.contains((a, b)));

  /// The wild tiles a [w]×[h] building at (i, j) needs cleared before it
  /// can stand there: empty when it fits now, null when it can't stand
  /// there even with them cleared.
  List<(int, int)>? toClear(int i, int j, int w, int h) {
    final wild = <(int, int)>[];
    for (var a = i; a < i + w; a++) {
      for (var b = j; b < j + h; b++) {
        if (!_buildable(a, b)) {
          if (!_wild(a, b)) return null;
          wild.add((a, b));
        }
      }
    }
    final was = [...wild];
    cleared.addAll(was);
    final ok = fits(i, j, w, h);
    cleared.removeAll(was);
    return ok ? wild : null;
  }

  /// Clears [tiles] of their trees and bushes: the ground is the town's to
  /// build on. With [fade] they fade away (a saved town's are just gone).
  void clearWild(Iterable<(int, int)> tiles, {bool fade = false}) {
    cleared.addAll(tiles);
    final going = [
      for (final p in _props)
        if (!p.inTown && !p.gone && cleared.contains(p.tile)) p,
    ];
    if (!fade) {
      for (final p in going) {
        p.gone = true;
      }
      return;
    }
    tweens
        .run(600, (e) {
          for (final p in going) {
            p.fade = 1 - e;
          }
        })
        .then((_) {
          for (final p in going) {
            p.gone = true;
          }
        });
  }

  /// Whether a [w]×[h] building can stand with its corner at tile (i, j).
  bool fits(int i, int j, int w, int h) {
    for (var a = i; a < i + w; a++) {
      for (var b = j; b < j + h; b++) {
        if (!_onIsland(a, b) ||
            !_buildable(a, b) ||
            _isBeach(a, b) ||
            _isLane(a, b) ||
            _isRiver(a, b) ||
            _isLake(a, b) ||
            _nearPlot(a, b) ||
            roads.contains((a, b)) ||
            placed.any(
              (t) => a >= t.i && a < t.i + t.w && b >= t.j && b < t.j + t.h,
            )) {
          return false;
        }
      }
    }
    return true;
  }

  /// The nearest place to tile (i, j) where a [w]×[h] building fits, for a
  /// build saved where the town has since laid a lane; null if nowhere
  /// near does.
  ({int i, int j})? nearestFit(int i, int j, int w, int h) {
    ({int i, int j})? best;
    var bestD = 1 << 30;
    for (var a = i - 6; a <= i + 6; a++) {
      for (var b = j - 6; b <= j + 6; b++) {
        final d = (a - i) * (a - i) + (b - j) * (b - j);
        if (d < bestD && fits(a, b, w, h)) {
          best = (i: a, j: b);
          bestD = d;
        }
      }
    }
    return best;
  }

  bool _showsReady(Placed p) =>
      p.visible && p.ready && p.pick == 0 && p.beds >= 1;

  /// Where a crop's "Ready!" sign hangs, in the world.
  Offset _readyAt(Placed p) =>
      iso(p.i * 4 + p.w * 2.0, p.j * 4 + p.h * 2.0) +
      Offset(0, -(p.w + p.h) * 8.0 - 10);

  Placed? placedAt(Offset screenPoint) {
    // A "Ready!" sign keeps its size as the town zooms out, so it can
    // stand off its crop: a tap on it is a tap on the crop (Hard, 30 Dec)
    final w = toWorld(screenPoint);
    for (final p in placed) {
      if (!_showsReady(p)) continue;
      final over = _readyAt(p);
      final sign = Rect.fromCenter(
        center: over + const Offset(0, -20),
        width: 96,
        height: 44,
      );
      if (_labelRect(sign, over).contains(w)) return p;
    }
    final t = tileAt(screenPoint);
    for (final e in placed) {
      if (t.i >= e.i - 1 &&
          t.i < e.i + e.w + 1 &&
          t.j >= e.j - 1 &&
          t.j < e.j + e.h + 1) {
        return e;
      }
    }
    return null;
  }

  bool hitsPlot(Offset screenPoint) {
    final t = toWorld(screenPoint), n = plotCenter;
    if ((t.dx - n.dx).abs() / 64 + (t.dy - n.dy).abs() / 32 <= 1.1) return true;
    final b = _bubbleBounds();
    return b != null && b.contains(t);
  }

  Region? badgeAt(Offset screenPoint) {
    if (!badgesVisible) return null;
    final w = toWorld(screenPoint);
    for (final b in _badges) {
      if (b.alpha > 0.02 && _labelRect(b.bounds, b.at).contains(w)) {
        return b.region;
      }
    }
    return null;
  }

  bool get plotOnScreen {
    final e = toScreen(plotCenter);
    return e.dx > 20 &&
        e.dx < screen.width - 20 &&
        e.dy > 60 &&
        e.dy < screen.height - 40;
  }

  /// The screen box of a placed building's art, for the focus wash.
  Rect placedBounds(Placed p) {
    final b = sprites.bounds(p.sprite, p.origin, 0.5, scaleY: p.scaleY);
    return Rect.fromLTRB(
      b.left * scale + x,
      b.top * scale + y,
      b.right * scale + x,
      b.bottom * scale + y,
    );
  }

  // ── placed buildings ──

  Placed addPlaced(String id, String art, int i, int j, int w, int h) {
    final p = Placed(id, art, i, j, w, h);
    placed.add(p);
    for (final prop in _props) {
      if (prop.wx >= i * 4 - 1 &&
          prop.wx < (i + w) * 4 + 1 &&
          prop.wy >= j * 4 - 1 &&
          prop.wy < (j + h) * 4 + 1) {
        prop.gone = true;
      }
    }
    return p;
  }

  /// Starts the building-site show; call the result to stop it.
  VoidCallback construction(int i, int j, int w, int h) {
    final c = _siteAt(i, j, w, h)..asked = true;
    // a build left part-way keeps its site going after this (update)
    return () => c.asked = false;
  }

  /// The building site on this footprint, started if there is none.
  _Construction _siteAt(int i, int j, int w, int h) {
    for (final c in _sites) {
      if (c.i == i && c.j == j && c.w == w && c.h == h) return c;
    }
    final c = _Construction(i, j, w, h);
    _sites.add(c);
    return c;
  }

  /// Work is waiting on the mayor's plot: the site is down, the house is
  /// not finished.
  bool get _plotWaiting =>
      _houseShown && _ghostSite && !(_houseSpec?.done ?? false);

  /// Clears the ground round [p] and hides the rest of the town's props,
  /// so the building being built stands alone.
  void calmAround(Placed p, bool on) {
    // the town fades out round the build and back in: never a pop
    if (on) {
      _calm = p;
      final from = _calmT;
      tweens.run(450, (e) => _calmT = lerp(from, 1, e), Ease.inOutCubic);
    } else {
      final from = _calmT;
      tweens.run(450, (e) => _calmT = lerp(from, 0, e), Ease.inOutCubic).then((
        _,
      ) {
        if (_calmT <= 0) _calm = null;
      });
    }
  }

  // ── the mayor's house ──

  void drawHouse(HouseSpec? spec, {required bool site}) {
    if (spec == null) stopCelebrate();
    _houseSpec = spec;
    _houseShown = true;
    _ghostSite = site;
  }

  /// The finished house: smoke from its chimney, the mayor at the door.
  /// (The clay house is one size, so [spec] no longer places the smoke.)
  void celebrate(HouseSpec spec) => _celebrateT = 0;

  void stopCelebrate() => _celebrateT = null;

  void setBubble(String? text) {
    _bubbleOn = text != null;
    // going: the words stay while the bubble fades out
    if (text == null) return;
    _bubbleText = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 15,
          height: 1.25,
          color: TownColors.ink,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 170);
  }

  Rect? _bubbleBounds() {
    final t = _bubbleText;
    if (t == null || !_bubbleOn) return null;
    final n = t.width + 28, r = t.height + 20;
    final c = plotCenter;
    final by = c.dy - 92 + math.sin(_t * 2.4) * 3;
    return _labelRect(
      Rect.fromLTWH(c.dx - n / 2, by - r, n, r + 11),
      _bubbleTip,
    );
  }

  // ── camera moves ──

  void layout(Size size) => screen = size;

  void focusPlot([double dy = 0]) {
    final t = plotCenter;
    _velocity = Offset.zero;
    _flight++;
    scale = _homeZoom;
    x = screen.width / 2 - (t.dx - 40) * _homeZoom;
    y = screen.height * 0.55 - t.dy * _homeZoom + dy;
  }

  /// The camera move in the air now. A new move, or a finger on the map,
  /// takes over from it: two moves never pull the camera two ways.
  int _flight = 0;

  Future<void> _fly(int ms, double toScale, double toX, double toY) {
    final s0 = scale, x0 = x, y0 = y;
    final mine = ++_flight;
    _velocity = Offset.zero;
    return tweens.run(ms, (e) {
      if (mine != _flight) return;
      scale = lerp(s0, toScale, e);
      x = lerp(x0, toX, e);
      y = lerp(y0, toY, e);
    }, Ease.inOutCubic);
  }

  /// The way in: the town opens seen from high over the valley, and the
  /// camera comes down to the mayor's plot. Whatever the story does next
  /// (a tap on the plot, a zoom) simply takes over.
  Future<void> glideIn() {
    final t = plotCenter;
    const high = 0.66;
    scale = high;
    x = screen.width / 2 - t.dx * high;
    y = screen.height * 0.4 - t.dy * high;
    return _fly(
      1700,
      _homeZoom,
      screen.width / 2 - (t.dx - 40) * _homeZoom,
      screen.height * 0.55 - t.dy * _homeZoom,
    );
  }

  Future<void> goHome() {
    final e = plotCenter;
    return _fly(
      600,
      _homeZoom,
      screen.width / 2 - (e.dx - 40) * _homeZoom,
      screen.height * 0.55 - e.dy * _homeZoom,
    );
  }

  /// Flies so the middle of a [w]×[h] footprint at tile (i, j) sits at
  /// ([fx], [fy]) of the screen, at [toScale].
  Future<void> lookAt(
    int i,
    int j,
    int w,
    int h, {
    double? toScale,
    double fy = 0.42,
    double fx = 0.5,
    int ms = 600,
  }) {
    final s = toScale ?? _homeZoom * 1.25;
    final c = iso(i * 4 + w * 2.0, j * 4 + h * 2.0);
    return _fly(
      ms,
      s,
      screen.width * fx - c.dx * s,
      screen.height * fy - c.dy * s,
    );
  }

  Future<bool> zoomBy(double factor) async {
    final r = scale;
    final i = (r * factor).clamp(minZoom, maxZoom);
    if ((i - r).abs() < 0.01) return false;
    final w = screen.width, h = screen.height;
    final a = (w / 2 - x) / r, o = (h / 2 - y) / r;
    _flight++;
    await tweens.run(260, (e) {
      final s = lerp(r, i, e);
      scale = s;
      x = w / 2 - a * s;
      y = h / 2 - o * s;
      clamp();
    }, Ease.inOutCubic);
    return true;
  }

  ({bool zoomIn, bool zoomOut}) get zoomRange =>
      (zoomIn: scale < maxZoom - 0.01, zoomOut: scale > minZoom + 0.01);

  void clamp() {
    final w = screen.width, h = screen.height;
    final r = (w / 2 - x) / scale, i = (h / 2 - y) / scale;
    final a = r.clamp(-420.0, 420.0), o = i.clamp(20.0, 760.0);
    if (a != r) x = w / 2 - a * scale;
    if (o != i) y = h / 2 - o * scale;
  }

  void zoomTo(double s) {
    final t = plotCenter;
    _flight++;
    scale = s;
    x = screen.width / 2 - t.dx * s;
    y = screen.height * 0.5 - t.dy * s;
  }

  /// The big move in to (or back out from) the mayor's plot.
  Future<void> zoom(bool zoomIn, {int ms = 900, double out = _homeZoom}) async {
    final r = plotCenter;
    final w = screen.width, h = screen.height;
    final s = zoomIn ? 3.2 : out;
    paused = true;
    final tx = w / 2 - (zoomIn || out != _homeZoom ? r.dx : r.dx - 40) * s;
    final ty =
        (zoomIn
            ? h * 0.42
            : out == _homeZoom
            ? h * 0.55
            : h * 0.5) -
        r.dy * s;
    await _fly(ms, s, tx, ty);
    paused = false;
  }

  // ── gestures (the Flutter side feeds these) ──

  void panStart() {
    _velocity = Offset.zero;
    _dragging = false;
  }

  void panUpdate(Offset delta, double scaleDelta, Offset focal) {
    if (paused) return;
    if (dragEnabled && delta != Offset.zero) {
      if (!_dragging) {
        _dragging = true;
        _flight++; // the finger takes the camera from a move in the air
        onDragStart?.call();
      }
      x += delta.dx;
      y += delta.dy;
    }
    if (zoomable && scaleDelta != 1) {
      _flight++;
      final ns = (scale * scaleDelta).clamp(minZoom, maxZoom);
      final k = ns / scale;
      x = focal.dx - (focal.dx - x) * k;
      y = focal.dy - (focal.dy - y) * k;
      scale = ns;
    }
    clamp();
  }

  void panEnd(Offset velocityPxPerSec) {
    if (paused || !dragEnabled) return;
    _velocity = velocityPxPerSec;
    _dragging = false;
  }

  // ── frame ──

  void update(double dt) {
    _t += dt;
    if (_velocity != Offset.zero && !paused) {
      x += _velocity.dx * dt;
      y += _velocity.dy * dt;
      _velocity *= math.pow(0.94, dt * 60).toDouble();
      if (_velocity.distance < 4) _velocity = Offset.zero;
      clamp();
    }
    final h = screen.height;
    final top = helperTop ?? h;
    for (final b in _badges) {
      final n = toScreen(b.at);
      final r = n.dy - 80 * _homeZoom, a = n.dy + 12;
      final o = r < 96 ? math.max(0.0, (r - 40) / 56) : 1.0;
      final s = ((math.min(top, h) - a) / 40).clamp(0.0, 1.0);
      b.alpha = math.min(o, s);
      final to = b.open ? 1.0 : 0.0;
      b.opened += (to - b.opened).clamp(-dt / 0.6, dt / 0.6);
    }
    if (_celebrateT != null) _celebrateT = _celebrateT! + dt;
    if (cropsGrow) {
      for (final p in placed) {
        final c = p.crop;
        if (p.done && c != null && c < 2 && p.pick == 0) {
          p.crop = math.min(2, c + dt / cropStageSeconds);
        }
      }
    }
    // the house's picture follows what has been built, by a cross-fade
    final art = _houseShown
        ? MapHouse.art(_houseSpec ?? const HouseSpec())
        : null;
    if (!_artSet) {
      _art = art;
      _artSet = _houseShown;
    } else if (art != _art) {
      _artWas = _art;
      _art = art;
      _artMix = 0;
    }
    // (the last change, to the finished house, takes a little longer)
    if (_artMix < 1) {
      final over = _art == 'n-house' && _artWas != null ? 0.6 : 0.35;
      _artMix = math.min(1, _artMix + dt / over);
    }
    // A build in progress is being worked on: the hammer keeps going on
    // every build left part-way (and on the mayor's plot while it waits),
    // not only while the fox is asking about it.
    final going = <String>{
      for (final p in placed)
        if (p.visible && !p.done) '${p.i},${p.j},${p.w},${p.h}',
      if (_plotWaiting) '${mayorPlot.i},${mayorPlot.j},2,2',
    };
    for (final p in placed) {
      if (p.visible && !p.done) _siteAt(p.i, p.j, p.w, p.h);
    }
    if (_plotWaiting) _siteAt(mayorPlot.i, mayorPlot.j, 2, 2);
    for (final c in _sites) {
      c.leaving = !(c.asked || going.contains(c.key));
    }
    _sites.removeWhere((c) => c.leaving && c.fade <= 0);
    // the glow and the speech bubble ease in and out
    _glowA += ((glowOn ? 1 : 0) - _glowA) * math.min(1.0, dt * 9);
    _bubbleA += ((_bubbleOn ? 1 : 0) - _bubbleA) * math.min(1.0, dt * 9);
    if (!_bubbleOn && _bubbleA < 0.02) _bubbleText = null;
    for (final c in _sites) {
      c.fade = (c.fade + (c.leaving ? -dt : dt) / 0.3).clamp(0.0, 1.0);
      c.t += dt;
      final t = (c.t * 1.6) % 1;
      Offset l(double a, double b) =>
          iso((c.i + a * c.w) * 4, (c.j + b * c.h) * 4);
      final m = l(0.5, 0.5), v = l(0.15, 0.2);
      if (t >= 0.25 && c.last < 0.25) c.puffs.add([m.dx, m.dy - 2, 0]);
      c.last = t;
      if (_rand.nextDouble() < dt * 1000 / 900) {
        c.puffs.add([
          v.dx + (_rand.nextDouble() - 0.5) * 30,
          v.dy + (_rand.nextDouble() - 0.5) * 10,
          0,
        ]);
      }
      for (var k = c.puffs.length - 1; k >= 0; k--) {
        c.puffs[k][2] += dt;
        if (c.puffs[k][2] > 1) c.puffs.removeAt(k);
      }
    }
  }

  final _rand = math.Random();

  void render(Canvas canvas) {
    if (!visible || alpha <= 0) return;
    final fade = alpha < 1;
    if (fade) {
      canvas.saveLayer(
        Offset.zero & screen,
        Paint()..color = Color.fromRGBO(0, 0, 0, alpha),
      );
    }
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);

    canvas.drawPicture(_ground);
    _renderRoads(canvas);
    _renderRipples(canvas);
    final c = _calm == null ? 0.0 : _calmT;
    // the rest of the town: all there, fading, or gone while a build is on
    if (c < 1) {
      if (c > 0) {
        canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - c));
      }
      if (_glowA > 0.01) _renderGlow(canvas);
      _renderProps(canvas, except: _calm);
      if (_houseShown && houseVisible) {
        final spec = _houseSpec ?? const HouseSpec();
        final waiting = _ghostSite && !spec.done;
        // its own bubble says so while that is up
        if (waiting && !_bubbleOn && ghostAlpha >= 1) {
          final built = [
            spec.walls,
            spec.roof,
            spec.chimneyTop,
          ].where((v) => v != null).length;
          final art = _art;
          final over = art == null
              ? plotCenter + const Offset(0, -34)
              : Offset(plotCenter.dx, sprites.bounds(art, _plotAt, 0.5).top);
          _atLabelSize(canvas, over, () => _renderTag(canvas, over, built, 3));
        }
      }
      // a build left part-way says so, above it; so does a crop that is
      // ready to pick
      for (final p in placed) {
        if (p.visible && !p.done && p.sprite.isNotEmpty) {
          final b = sprites.bounds(p.sprite, p.origin, 0.5);
          final over = Offset(b.center.dx, b.top);
          _atLabelSize(
            canvas,
            over,
            () => _renderTag(canvas, over, p.stage, p.pieces),
          );
        } else if (_showsReady(p)) {
          final over = _readyAt(p);
          _atLabelSize(canvas, over, () => _renderReady(canvas, over));
        }
      }
      if (_celebrateT != null) _renderCelebrate(canvas);
      if (c > 0) canvas.restore();
    }
    final calm = _calm;
    if (calm != null) _renderCalm(canvas, calm, c);
    if (placing != null) _renderPlacing(canvas, placing!);
    if (c < 1) {
      if (c > 0) {
        canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - c));
      }
      if (fogVisible) _renderFog(canvas);
      if (jobPinsVisible) _renderPins(canvas);
      if (badgesVisible) {
        for (final b in _badges) {
          _atLabelSize(canvas, b.at, () => b.render(canvas));
        }
      }
      if (c > 0) canvas.restore();
    }
    _renderBubble(canvas);
    canvas.restore();
    if (fade) canvas.restore();
  }

  /// The build alone on a calm lawn, coming in as the town goes out.
  void _renderCalm(Canvas canvas, Placed calm, double c) {
    final centre = iso(calm.i * 4 + calm.w * 2.0, calm.j * 4 + calm.h * 2.0);
    final o = (calm.w + calm.h) * 4 * 1.25 + 170, s = o / 2;
    canvas.drawOval(
      Rect.fromCenter(center: centre, width: (o + 14) * 2, height: (s + 7) * 2),
      flat(TownColors.grass, 0.6 * c),
    );
    canvas.drawOval(
      Rect.fromCenter(center: centre, width: o * 2, height: s * 2),
      flat(TownColors.grass, c),
    );
    // its picture stays clear: the questions build it, piece by piece
    _drawPlaced(canvas, calm);
  }

  /// Light on the river: a few short glints drifting downstream, in the
  /// town's stretch of it (not under the bridge, not out in the haze).
  void _renderRipples(Canvas canvas) {
    for (var k = 0; k < 9; k++) {
      final life = (_t * 0.16 + k * 0.37) % 1;
      final x = -40 + ((k * 61.0 + _t * 9) % 215);
      final y = 492 + (k * 7 % 5) * 6.0 + 5 * math.sin(x / 50);
      final a = math.sin(life * math.pi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, y),
            width: 9 + (k % 3) * 4.0,
            height: 1.6,
          ),
          const Radius.circular(0.8),
        ),
        flat(TownColors.white, 0.5 * a),
      );
    }
  }

  Offset get _plotAt => iso(mayorPlot.i * 4.0, mayorPlot.j * 4.0);

  /// The mayor's plot: empty with its pegs, the roped-off site, the house
  /// as far as it has been built, or the finished house.
  void _renderHouse(Canvas canvas) {
    final at = _plotAt;
    final spec = _houseSpec ?? const HouseSpec();
    final now = _art, was = _artWas;
    final changing = _artMix < 1;
    // the bare plot goes as the walls come
    final bare = now == null
        ? 1.0
        : was == null && changing
        ? 1 - _artMix
        : 0.0;
    _plotMark(canvas, mayorPlot.i, mayorPlot.j, bare);
    if (_ghostSite && !spec.done) {
      _renderMat(canvas, mayorPlot.i, mayorPlot.j, 2, 2, ghostAlpha);
    }
    if (_ghostSite && bare > 0) {
      sprites.draw(
        canvas,
        MapHouse.site,
        at + Offset(0, ghostDy),
        0.5,
        alpha: ghostAlpha * bare,
      );
    }
    // the finished house is drawn from a little further round than its
    // stages, so it does not fade in over them (two houses at once): the
    // last stage dips, and the finished house springs up in its place
    if (was != null && changing && now != null && spec.done) {
      const dip = 0.4;
      final first = _artMix < dip;
      final k = first
          ? 1 - 0.12 * Ease.inOutCubic(_artMix / dip)
          : 0.88 + 0.12 * Ease.outBack((_artMix - dip) / (1 - dip));
      final foot = plotCenter + const Offset(0, 22);
      canvas.save();
      canvas.translate(foot.dx, foot.dy);
      canvas.scale(1 + (1 - k) * 0.5, k);
      canvas.translate(-foot.dx, -foot.dy);
      sprites.draw(canvas, first ? was : now, at, 0.5);
      canvas.restore();
      return;
    }
    if (was != null && changing) {
      sprites.draw(canvas, was, at, 0.5, alpha: now == null ? 1 - _artMix : 1);
    }
    if (now != null) sprites.draw(canvas, now, at, 0.5, alpha: _artMix);
  }

  void _renderProps(Canvas canvas, {Placed? except}) {
    // back to front, by depth: the scenery, the mayor's house, the placed
    // buildings and any building site
    // a build still to finish lies on a red carpet
    for (final p in placed) {
      if (p.visible && !p.done && !identical(p, except)) {
        _renderMat(canvas, p.i, p.j, p.w, p.h, 1);
      }
    }
    final items = <(double, void Function())>[];
    if (_dressed) {
      // only what is on the screen (and a tree's height round it)
      final seen = Rect.fromLTWH(
        -x / scale,
        -y / scale,
        screen.width / scale,
        screen.height / scale,
      ).inflate(64);
      for (final p in _props) {
        if (p.gone || !p.visible || !seen.contains(p.at)) continue;
        // the trees lean a little in the breeze, each in its own time
        final lean = p.kind.startsWith('tree')
            ? math.sin(_t * 1.15 + p.wx * 0.7 + p.wy * 0.4) * 0.02
            : 0.0;
        items.add((
          p.at.dy,
          p.fade >= 1
              ? () => kit.draw(canvas, p.kind, p.at, far: !p.inTown, lean: lean)
              : () {
                  // fading away as it is cleared
                  canvas.saveLayer(
                    null,
                    Paint()..color = Color.fromRGBO(0, 0, 0, p.fade),
                  );
                  kit.draw(canvas, p.kind, p.at, far: !p.inTown, lean: lean);
                  canvas.restore();
                },
        ));
      }
      for (final (k, f) in folk.indexed) {
        final now = f.at(_t);
        final lie = f.cow ? _lying(k) : 0.0;
        final moo = f.cow ? _t - (_moo[k] ?? -99) : 99.0;
        final i = (now.wx / 4).floor(), j = (now.wy / 4).floor();
        // a build put down where it stood has taken its place
        if (placed.any(
          (b) => i >= b.i && i < b.i + b.w && j >= b.j && j < b.j + b.h,
        )) {
          continue;
        }
        final at = iso(now.wx, now.wy);
        items.add((
          at.dy,
          () {
            if (f.rig != null) {
              // a walker's shadow stays on the ground under it (its
              // picture has none, so the legs can move)
              canvas.drawOval(
                Rect.fromCenter(
                  center: at + const Offset(0, -0.6),
                  width: 11,
                  height: 4.2,
                ),
                _folkShade,
              );
            }
            if (f.cow && (lie > 0 || moo < 1.6)) {
              _drawCow(canvas, f, now.art, at, now.tilt, lie, moo, k);
              return;
            }
            // a change of pose fades from one picture into the other: in a
            // layer of their own, added together, so where both cover the
            // animal it stays solid rather than going see-through
            final fading = now.other != null && now.mix > 0;
            if (fading) canvas.saveLayer(null, Paint());
            sprites.drawFigure(
              canvas,
              now.art,
              at + Offset(0, -now.lift),
              0.5,
              face: now.face,
              tilt: now.tilt,
              stride: now.stride,
              rig: f.rig,
              opacity: 1 - now.mix,
            );
            if (fading) {
              sprites.drawFigure(
                canvas,
                now.other!,
                at + Offset(0, -now.lift),
                0.5,
                face: now.face,
                tilt: now.tilt,
                opacity: now.mix,
                blend: BlendMode.plus,
              );
              canvas.restore();
            }
          },
        ));
      }
    }
    if (_houseShown && houseVisible) {
      // a little in front of its middle: what stands at its front
      // corners is drawn over it, what stands beside it is not
      items.add((plotCenter.dy + 14, () => _renderHouse(canvas)));
    }
    for (final p in placed) {
      if (p.visible && !identical(p, except)) {
        items.add((p.z, () => _drawPlaced(canvas, p)));
      }
    }
    // with the rest of the town, so they fade with it when a build starts
    for (final site in _sites) {
      items.add((site.z, () => _renderSite(canvas, site)));
    }
    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final it in items) {
      it.$2();
    }
  }

  // ── the cows' naps ──

  /// Each cow's nap, by the game's clock: when it lies down, when it gets
  /// up by itself, and when it last got up (woken or not).
  final _naps = <int, ({double down, double up, double rose})>{};

  /// When each cow last mooed (a finger on it).
  final _moo = <int, double>{};

  static const _napDown = 1.6, _napUp = 0.8, _awake = 28.0, _asleep = 40.0;

  ({double down, double up, double rose}) _nap(int k) {
    // the first nap comes after a while in town, each cow in its own time
    final first = 12 + folk[k].phase * 5;
    var n = _naps[k] ??= (down: first, up: first + _asleep, rose: -99.0);
    while (_t >= n.up) {
      // slept enough: up by itself, and down again later
      final rose = n.up;
      n = (down: rose + _awake, up: rose + _awake + _asleep, rose: rose);
    }
    return _naps[k] = n;
  }

  /// How far cow [k] is lying down: 0 standing, 1 lying.
  double _lying(int k) {
    final n = _nap(k);
    final u = _t >= n.down
        ? ((_t - n.down) / _napDown).clamp(0.0, 1.0)
        : 1 - ((_t - n.rose) / _napUp).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  /// Whether cow [k] is out on the grass (a build may stand there now).
  bool _cowShown(Folk f) {
    final i = (f.wx / 4).floor(), j = (f.wy / 4).floor();
    return !placed.any(
      (b) => i >= b.i && i < b.i + b.w && j >= b.j && j < b.j + b.h,
    );
  }

  /// A finger on a cow at screen point [p]: one lying down gets up, one
  /// standing gives a little jump, and either way it moos. False when no
  /// cow is there.
  bool pokeCow(Offset p) {
    final w = toWorld(p);
    for (final (k, f) in folk.indexed) {
      if (!f.cow || !_cowShown(f)) continue;
      final at = iso(f.wx, f.wy);
      if (!sprites.bounds(f.art, at, 0.5).inflate(6).contains(w)) continue;
      final r = _lying(k), n = _nap(k);
      if (r > 0 || _t >= n.down) {
        // up it gets, from as far down as it was; and stays up a while
        _naps[k] = (
          down: _t + _awake,
          up: _t + _awake + _asleep,
          rose: _t - (1 - r) * _napUp,
        );
      } else if (n.down - _t < 8) {
        // just poked: not straight back to sleep
        _naps[k] = (down: _t + 12, up: _t + 12 + _asleep, rose: n.rose);
      }
      _moo[k] = _t;
      return true;
    }
    return false;
  }

  /// Whether cow [k] is asleep (for tests).
  @visibleForTesting
  bool cowAsleep(int k) => _lying(k) >= 1;

  /// Where cow [k] stands on the screen (for tests).
  @visibleForTesting
  Offset cowOnScreen(int k) {
    final f = folk[k];
    return toScreen(sprites.bounds(f.art, iso(f.wx, f.wy), 0.5).center);
  }

  /// Runs the town's clock on by [seconds] (for tests).
  @visibleForTesting
  void tick(double seconds) => _t += seconds;

  final _cowText = <String, TextPainter>{};

  TextPainter _cowWord(String w, double size) =>
      _cowText['$w$size'] ??= TextPainter(
        text: TextSpan(
          text: w,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: TownColors.white,
            shadows: const [
              Shadow(color: Color(0x99243A16), offset: Offset(0, 1)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  /// A cow lying down by [lie] (its belly on the grass, legs folded),
  /// asleep with its Zzz, or just poked: a jump and a "Moo!".
  void _drawCow(
    Canvas canvas,
    Folk f,
    String art,
    Offset at,
    double tilt,
    double lie,
    double moo,
    int k,
  ) {
    // lying, it holds its head up (the grazing pose would have its nose
    // in the ground)
    final pose = lie > 0 ? 'n-cow-a' : art;
    final b = sprites.bounds(pose, at, 0.5);
    // lying, the body comes down until its belly rests on the grass, just
    // above where it stood, and the legs fold away under it: the picture
    // is cut at the belly (a round one, not a straight line at the
    // ground, which read as the cow sinking into it) and small folded
    // legs show at its side
    final belly = b.top + b.height * 0.775;
    final drop = (at.dy - 1.2 - belly) * lie;
    final cut = b.bottom + 4 + (belly - b.bottom - 4) * lie;
    // a jump when poked, only standing
    final jump = moo < 0.45 && lie == 0
        ? math.sin(math.pi * moo / 0.45) * 3.0
        : 0.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: at + const Offset(0, -0.4),
        width: b.width * (0.55 + 0.25 * lie),
        height: 4.5 + lie,
      ),
      _folkShade,
    );
    final tuck = ((lie - 0.4) / 0.6).clamp(0.0, 1.0);
    // the back leg, folded behind the body
    if (tuck > 0) {
      _foldedLeg(
        canvas,
        Offset(b.left + b.width * 0.24, at.dy - 2.2),
        -1,
        tuck,
      );
    }
    canvas.save();
    final r = 5.0 * lie;
    canvas.clipPath(
      Path()
        ..addRect(Rect.fromLTRB(b.left - 30, b.top - 60, b.right + 30, cut - r))
        ..addRRect(
          RRect.fromLTRBAndCorners(
            b.left + b.width * 0.04,
            cut - r - 1,
            b.left + b.width * 0.8,
            cut,
            bottomLeft: Radius.circular(r),
            bottomRight: Radius.circular(r),
          ),
        ),
    );
    sprites.drawFigure(
      canvas,
      pose,
      at + Offset(0, drop - jump),
      0.5,
      face: 1,
      // asleep, it breathes slowly
      tilt: lie > 0 ? math.sin(_t * 0.6 + f.phase) * 0.008 : tilt,
    );
    canvas.restore();
    // the front legs, folded forward under its chest
    if (tuck > 0) {
      _foldedLeg(canvas, Offset(b.left + b.width * 0.5, at.dy - 1.5), 1, tuck);
      _foldedLeg(canvas, Offset(b.left + b.width * 0.63, at.dy - 1.9), 1, tuck);
    }
    final top = Offset(b.right - 6, b.top + drop - 2);
    if (lie >= 1) {
      // Zzz: three letters drifting up from its head, one after another
      for (var z = 0; z < 3; z++) {
        final u = (_t * 0.45 + z / 3 + k * 0.17) % 1.0;
        final a = u < 0.2 ? u / 0.2 : (1 - u) / 0.8;
        final t = _cowWord(z == 2 ? 'Z' : 'z', 7.0 + z * 1.6);
        canvas.saveLayer(
          null,
          Paint()..color = Color.fromRGBO(0, 0, 0, a.clamp(0.0, 1.0)),
        );
        t.paint(canvas, top + Offset(u * 8, -u * 18 - t.height));
        canvas.restore();
      }
    }
    if (moo < 1.6) {
      final a = moo < 1.2 ? 1.0 : (1.6 - moo) / 0.4;
      final t = _cowWord('Moo!', 9);
      final c = top + Offset(-t.width / 2, -14 - moo * 6);
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, a.clamp(0.0, 1.0)),
      );
      t.paint(canvas, c);
      canvas.restore();
    }
  }

  static final _legSkin = Paint()..color = const Color(0xFFE9D3AC);
  static final _legEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.6
    ..color = const Color(0xFFB89A70);
  static final _hoof = Paint()..color = const Color(0xFF6B4226);

  /// A cow's leg folded under it as it lies: a short round shin along the
  /// grass from [at], pointing [dir] (1 forward, -1 back), with its hoof.
  void _foldedLeg(Canvas canvas, Offset at, double dir, double a) {
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, a));
    final shin = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: at + Offset(dir * 1.3, 0),
        width: 4.6,
        height: 2.6,
      ),
      const Radius.circular(1.3),
    );
    canvas.drawRRect(shin, _legSkin);
    canvas.drawRRect(shin, _legEdge);
    canvas.drawOval(
      Rect.fromCenter(
        center: at + Offset(dir * 3.5, 0.1),
        width: 2.6,
        height: 2.8,
      ),
      _hoof,
    );
    canvas.restore();
  }

  /// Work waiting: a red carpet with a gold edge under the footprint,
  /// glowing gently, so a build left part-way is plain to see on the map.
  void _renderMat(Canvas canvas, int i, int j, int w, int h, double alpha) {
    if (alpha <= 0) return;
    List<Offset> ring(double m) => [
      iso(i * 4 - m, j * 4 - m),
      iso((i + w) * 4 + m, j * 4 - m),
      iso((i + w) * 4 + m, (j + h) * 4 + m),
      iso(i * 4 - m, (j + h) * 4 + m),
    ];
    final pulse = 0.8 + 0.12 * math.sin(_t * 2.2);
    final carpet = roundPoly(ring(0.9), 8);
    canvas.drawPath(carpet, flat(const Color(0xFFD9443F), pulse * alpha));
    canvas.drawPath(
      carpet,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xFFFFD257).withValues(alpha: alpha),
    );
    // a stitched line inside the edge
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFF1C7).withValues(alpha: 0.85 * alpha);
    for (final m in roundPoly(ring(0.45), 6).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), stitch);
      }
    }
  }

  final _tagText = <String, TextPainter>{};

  /// "Still to build": a little red sign with a hammer and how far along
  /// ("1/4"), bobbing over a build left part-way.
  void _renderTag(Canvas canvas, Offset over, int done, int of) {
    final label = !tagCounts
        ? ''
        : of > 0
        ? '$done/$of'
        : '…';
    final t = _tagText[label] ??= TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w900,
          fontSize: 12,
          height: 1.1,
          color: TownColors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = label.isEmpty ? 28.0 : t.width + 34, h = 24.0;
    final c = over + Offset(0, -20 + math.sin(_t * 2.6) * 3);
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: w, height: h),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      box.shift(const Offset(0, 2.5)),
      flat(const Color(0xFF9E2B2B)),
    );
    canvas.drawPath(
      roundPoly([
        c + const Offset(-6, 11),
        c + const Offset(6, 11),
        c + const Offset(0, 19),
      ], 2),
      flat(const Color(0xFFE5484D)),
    );
    canvas.drawRRect(box, flat(const Color(0xFFE5484D)));
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = TownColors.white.withValues(alpha: 0.9),
    );
    // the hammer
    canvas.save();
    canvas.translate(label.isEmpty ? c.dx : c.dx - w / 2 + 13, c.dy + 1);
    canvas.rotate(-0.6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-1.3, -6, 2.6, 12),
        const Radius.circular(1.3),
      ),
      flat(const Color(0xFFFFE3B0)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -9, 10, 5),
        const Radius.circular(2),
      ),
      flat(TownColors.white),
    );
    canvas.restore();
    t.paint(canvas, Offset(c.dx - w / 2 + 24, c.dy - t.height / 2));
  }

  void _drawPlaced(Canvas canvas, Placed p) {
    if (p.sprite.isEmpty) return;
    final crop = p.crop;
    if (crop == null || !p.done) {
      // made bigger: taller and a little wider, and at the top size a
      // flag on top
      final k = p.done && p.size > 1
          ? 1 + 0.14 * (p.size - 1 - (1 - p.grow))
          : 1.0;
      sprites.draw(canvas, p.sprite, p.origin, 0.5 * k, scaleY: p.scaleY);
      if (p.done && p.size >= 3) {
        final top = sprites.bounds(p.sprite, p.origin, 0.5 * k).topCenter;
        final a = p.grow;
        canvas.drawRect(
          Rect.fromLTWH(top.dx - 0.8, top.dy - 16 * a, 1.6, 16 * a),
          flat(TownColors.woodDk),
        );
        canvas.drawPath(
          Path()
            ..moveTo(top.dx + 0.8, top.dy - 16 * a)
            ..lineTo(top.dx + 0.8 + 10 * a, top.dy - 12.5 * a)
            ..lineTo(top.dx + 0.8, top.dy - 9 * a)
            ..close(),
          flat(const Color(0xFFE5574B)),
        );
      }
      return;
    }
    // a finished patch is its beds, as far as the crop has grown
    if (p.beds < 1) {
      sprites.draw(canvas, p.sprite, p.origin, 0.5, alpha: 1 - p.beds);
    }
    final stage = crop.floor().clamp(0, 2);
    // the next stage comes up through the last of this one
    final coming = stage < 2
        ? ((crop - stage - 0.8) / 0.2).clamp(0.0, 1.0)
        : 0.0;
    for (var row = 0; row < p.w + p.h - 1; row++) {
      for (var a = 0; a < p.w; a++) {
        final b = row - a;
        if (b < 0 || b >= p.h) continue;
        final at = iso((p.i + a) * 4 + 2.0, (p.j + b) * 4 + 2.0);
        if (p.pick > 0) {
          sprites.draw(canvas, cropArt[0], at, 0.5, alpha: p.beds);
          sprites.draw(
            canvas,
            cropArt[2],
            at,
            0.5,
            alpha: p.beds * (1 - p.pick),
          );
        } else {
          sprites.draw(canvas, cropArt[stage], at, 0.5, alpha: p.beds);
          if (coming > 0) {
            sprites.draw(
              canvas,
              cropArt[stage + 1],
              at,
              0.5,
              alpha: p.beds * coming,
            );
          }
        }
      }
    }
  }

  TextPainter? _readyText;

  /// "Ready!": a little green sign with a carrot, bobbing over a crop
  /// that can be picked.
  void _renderReady(Canvas canvas, Offset over) {
    final t = _readyText ??= TextPainter(
      text: const TextSpan(
        text: 'Ready!',
        style: TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w900,
          fontSize: 12,
          height: 1.1,
          color: TownColors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = t.width + 36, h = 24.0;
    final c = over + Offset(0, -20 + math.sin(_t * 2.6) * 3);
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: w, height: h),
      const Radius.circular(12),
    );
    const green = Color(0xFF3F9A4C);
    canvas.drawRRect(
      box.shift(const Offset(0, 2.5)),
      flat(const Color(0xFF2C7038)),
    );
    canvas.drawPath(
      roundPoly([
        c + const Offset(-6, 11),
        c + const Offset(6, 11),
        c + const Offset(0, 19),
      ], 2),
      flat(green),
    );
    canvas.drawRRect(box, flat(green));
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = TownColors.white.withValues(alpha: 0.9),
    );
    // the carrot
    canvas.save();
    canvas.translate(c.dx - w / 2 + 14, c.dy + 0.5);
    canvas.rotate(0.5);
    canvas.drawPath(
      roundPoly(const [Offset(-3.6, -3), Offset(3.6, -3), Offset(0, 8)], 1.6),
      flat(const Color(0xFFFF9A3D)),
    );
    for (final dx in const [-2.4, 0.0, 2.4]) {
      canvas.drawLine(
        const Offset(0, -3),
        Offset(dx, -7.6),
        Paint()
          ..color = const Color(0xFFB9F08A)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
    t.paint(canvas, Offset(c.dx - w / 2 + 25, c.dy - t.height / 2));
  }

  void _renderGlow(Canvas canvas) {
    final e = mayorPlot.i * 4.0, t = mayorPlot.j * 4.0;
    final path = roundPoly([
      iso(e, t),
      iso(e + 8, t),
      iso(e + 8, t + 8),
      iso(e, t + 8),
    ], 8);
    final a = (0.55 + math.sin(_t * 3) * 0.35) * _glowA;
    canvas.drawPath(path, flat(TownColors.white, 0.35 * a));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = TownColors.white.withValues(alpha: a.clamp(0, 1)),
    );
  }

  void _renderBubble(Canvas canvas) {
    final t = _bubbleText;
    if (t == null || _bubbleA < 0.02) return;
    final soft = _bubbleA < 0.98;
    if (soft) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, _bubbleA),
      );
    }
    canvas.save();
    final tip = _bubbleTip;
    canvas.translate(tip.dx, tip.dy);
    canvas.scale(_labelScale);
    canvas.translate(-tip.dx, -tip.dy);
    final n = t.width + 28, r = t.height + 20;
    final c = plotCenter;
    final by = c.dy - 92 + math.sin(_t * 2.4) * 3;
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - n / 2, by - r, n, r),
      const Radius.circular(16),
    );
    canvas.drawRRect(box, flat(TownColors.white));
    canvas.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = TownColors.ink.withValues(alpha: 0.12),
    );
    canvas.drawPath(
      roundPoly([
        Offset(c.dx - 10, by - 2),
        Offset(c.dx + 10, by - 2),
        Offset(c.dx, by + 11),
      ], 3),
      flat(TownColors.white),
    );
    t.paint(canvas, Offset(c.dx - t.width / 2, by - 10 - t.height));
    canvas.restore();
    if (soft) canvas.restore();
  }

  void _renderFog(Canvas canvas) {
    final boxes = [
      for (final e in placed)
        () {
          final pts = [
            iso(e.i * 4.0, e.j * 4.0),
            iso((e.i + e.w) * 4.0, e.j * 4.0),
            iso(e.i * 4.0, (e.j + e.h) * 4.0),
            iso((e.i + e.w) * 4.0, (e.j + e.h) * 4.0),
          ];
          final xs = pts.map((p) => p.dx), ys = pts.map((p) => p.dy);
          return Rect.fromLTRB(
            xs.reduce(math.min),
            ys.reduce(math.min) - 150,
            xs.reduce(math.max),
            ys.reduce(math.max),
          );
        }(),
    ];
    for (final c in _clouds) {
      final n = c[0], r = c[1], i = c[2];
      final a = Rect.fromLTRB(n - 46 * i, r - 61 * i, n + 46 * i, r + 19 * i);
      if (boxes.any((e) => e.overlaps(a))) continue;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(n, r + 10 * i),
          width: 92 * i,
          height: 18 * i,
        ),
        flat(const Color(0xFF3A5A8A), 0.06),
      );
      for (final (dx, dy, rad) in const [
        (-26.0, 0.0, 16.0),
        (-8.0, -10.0, 21.0),
        (14.0, -6.0, 18.0),
        (30.0, 2.0, 13.0),
        (0.0, 4.0, 18.0),
      ]) {
        canvas.drawCircle(
          Offset(n + dx * i, r + dy * i - 30 * i),
          rad * i,
          flat(TownColors.white, 0.82),
        );
      }
    }
  }

  void _renderCelebrate(Canvas canvas) {
    final u = _celebrateT!;
    // the top of the clay house's chimney
    final q = plotCenter + const Offset(-10, -92);
    final c = q.dx, l = q.dy;
    // the mayor steps out of the door and hops for joy
    final k = math.min(1.0, u / 0.8);
    final hop = u < 3 ? (math.sin(u * 4)).abs() * 2.5 : 0.0;
    sprites.draw(
      canvas,
      mayorArt,
      plotCenter + Offset(-50 - k * 6, -5 + k * 3 - hop),
      0.5,
      alpha: k,
    );
    for (var i = 0; i < 4; i++) {
      final m = (u * 0.6 + i / 4) % 1;
      canvas.drawCircle(
        Offset(c + math.sin(m * 6 + i) * 4, l - 4 - m * 30),
        3 + m * 5,
        flat(TownColors.white, 0.75 * (1 - m)),
      );
    }
  }

  void _renderSite(Canvas canvas, _Construction c) {
    if (c.fade <= 0) return;
    final soft = c.fade < 1;
    if (soft) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, c.fade));
    }
    Offset l(double a, double b) =>
        iso((c.i + a * c.w) * 4, (c.j + b * c.h) * 4);
    final u = l(0.78, 0.22), f = l(0.22, 0.8), m = l(0.5, 0.5);
    final g = l(0.92, 0.95);
    final s = c.t;
    // the plank stack
    canvas.drawOval(
      Rect.fromCenter(center: Offset(u.dx, u.dy + 2), width: 36, height: 12),
      flat(TownColors.shadow, 0.14),
    );
    for (var e = 0; e < 4; e++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(u.dx - 16 + (e % 2) * 2, u.dy - 5 - e * 4, 30, 4.5),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        r,
        clay(e.isOdd ? TownColors.wood : const Color(0xFFD9A066), r.outerRect),
      );
    }
    // the brick pile
    canvas.drawOval(
      Rect.fromCenter(center: Offset(f.dx, f.dy + 2), width: 30, height: 10),
      flat(TownColors.shadow, 0.14),
    );
    for (final (dx, dy) in const [
      (-9.0, 0.0),
      (0.0, 0.0),
      (9.0, 0.0),
      (-4.5, -5.0),
      (4.5, -5.0),
      (0.0, -10.0),
    ]) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(f.dx + dx - 4.5, f.dy + dy - 5, 9, 5),
        const Radius.circular(1.6),
      );
      canvas.drawRRect(r, clay(const Color(0xFFD9785A), r.outerRect));
    }
    // the post being hammered in
    final t = (s * 1.6) % 1;
    final sink = math.min(4.0, s * 0.4) % 4;
    final post = RRect.fromRectAndRadius(
      Rect.fromLTWH(m.dx - 2, m.dy - 12 + sink, 4, 12 - sink),
      const Radius.circular(1.6),
    );
    canvas.drawRRect(post, clay(TownColors.woodDk, post.outerRect));
    // a plank walking in
    final r = (s * 0.35) % 1;
    final px = lerp(g.dx, u.dx + 4, r);
    final py = lerp(g.dy, u.dy - 22, r) - (math.sin(r * math.pi * 6)).abs() * 2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px, lerp(g.dy, u.dy, r) + 2),
        width: 20,
        height: 6,
      ),
      flat(TownColors.shadow, 0.1 * (1 - r)),
    );
    final plank = RRect.fromRectAndRadius(
      Rect.fromLTWH(px - 13, py - 3, 26, 4.5),
      const Radius.circular(2),
    );
    canvas.drawRRect(
      plank,
      clay(
        const Color(0xFFD9A066),
        plank.outerRect,
        alpha: r > 0.9 ? (1 - r) * 10 : 1,
      ),
    );
    // dust
    for (final n in c.puffs) {
      for (final e in const [-5.0, 0.0, 5.0]) {
        canvas.drawCircle(
          Offset(n[0] + e * (1 + n[2]), n[1] - n[2] * 12 - e.abs() * 0.4),
          3 + n[2] * 5,
          flat(const Color(0xFFF6EEDF), 0.8 * (1 - n[2])),
        );
      }
    }
    // the hammer
    canvas.save();
    canvas.translate(m.dx + 9, m.dy - 6);
    canvas.rotate(
      t < 0.25
          ? lerp(-1.1, 0.35, t / 0.25)
          : lerp(0.35, -1.1, (t - 0.25) / 0.75),
    );
    final handle = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-1.6, -15, 3.2, 16),
      const Radius.circular(1.6),
    );
    canvas.drawRRect(handle, clay(TownColors.woodDk, handle.outerRect));
    final headR = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-6, -19, 12, 6),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(headR, clay(const Color(0xFF8F97A8), headR.outerRect));
    canvas.restore();
    if (soft) canvas.restore();
  }

  void _renderPlacing(Canvas canvas, PlacingGhost p) {
    final ok = fits(p.i, p.j, p.w, p.h);
    p.fits = ok;
    final clearable = !ok && (toClear(p.i, p.j, p.w, p.h)?.isNotEmpty ?? false);
    for (var o = p.i; o < p.i + p.w; o++) {
      for (var t = p.j; t < p.j + p.h; t++) {
        final path = roundPoly([
          iso(o * 4 + 0.2, t * 4 + 0.2),
          iso(o * 4 + 3.8, t * 4 + 0.2),
          iso(o * 4 + 3.8, t * 4 + 3.8),
          iso(o * 4 + 0.2, t * 4 + 3.8),
        ], 5);
        canvas.drawPath(
          path,
          flat(
            ok
                ? const Color(0xFF9BE27A)
                // trees to clear: a warm yellow, as the lit Place here
                : clearable
                ? const Color(0xFFF2D46B)
                : const Color(0xFFC9CCD6),
            0.6,
          ),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = TownColors.white.withValues(alpha: 0.9),
        );
      }
    }
    sprites.draw(
      canvas,
      'cat-${p.art}',
      iso(p.i * 4.0, p.j * 4.0),
      0.5,
      alpha: 0.82,
    );
  }
}

/// A building being dragged round the map before it is placed.
class PlacingGhost {
  PlacingGhost(this.art, this.i, this.j, this.w, this.h);
  final String art;
  int i, j;
  final int w, h;
  bool fits = false;
}

class _Badge {
  _Badge(this.region) {
    _name = TextPainter(
      text: TextSpan(
        text: region.name,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w900,
          fontSize: 14,
          height: 1.2,
          color: Color(0xFF4A3010),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    TextPainter sub(String text, Color color) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 11,
          height: 1.2,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // a place to look at only: its name, and no word of opening one day
    _sub = sub(
      region.land == null ? '' : 'Not explored yet',
      const Color(0xFF6B5A45),
    );
    _subOpen = sub('Open!', const Color(0xFF2F6B2A));
    _w = [96.0, _name.width + 26, _sub.width + 26].reduce(math.max);
  }

  /// The land is open; [opened] goes from 0 to 1 as the sign changes.
  bool open = false;
  double opened = 0;

  final Region region;
  late final TextPainter _name, _sub, _subOpen;
  late final double _w;
  double alpha = 1;

  Offset get at => iso(region.ai * 4 + 2, region.aj * 4 + 2);
  Rect get bounds =>
      Rect.fromLTRB(at.dx - _w / 2, at.dy - 76, at.dx + _w / 2, at.dy + 10);

  void render(Canvas canvas) {
    if (alpha <= 0.02) return;
    final p = at;
    final layer = alpha < 1;
    if (layer) {
      canvas.saveLayer(
        bounds.inflate(8),
        Paint()..color = Color.fromRGBO(0, 0, 0, alpha),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: Offset(p.dx, p.dy + 4), width: 32, height: 12),
      flat(TownColors.shadow, 0.14),
    );
    final post = RRect.fromRectAndRadius(
      Rect.fromLTWH(p.dx - 2.5, p.dy - 66, 5, 70),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(post, clay(const Color(0xFF917145), post.outerRect));
    final plate = RRect.fromRectAndRadius(
      Rect.fromLTWH(p.dx - _w / 2, p.dy - 76, _w, 46),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      plate.shift(const Offset(0, 2.5)),
      flat(
        Color.lerp(const Color(0xFFDDBE8C), const Color(0xFF9CC98A), opened)!,
      ),
    );
    canvas.drawRRect(
      plate,
      flat(
        Color.lerp(const Color(0xFFFCE9C9), const Color(0xFFDFF3D2), opened)!,
      ),
    );
    _name.paint(
      canvas,
      Offset(
        p.dx - _name.width / 2,
        region.land == null ? p.dy - 53 - _name.height / 2 : p.dy - 71,
      ),
    );
    for (final (t, k) in [(_sub, 1 - opened), (_subOpen, opened)]) {
      if (k <= 0.01) continue;
      final at = Offset(p.dx - t.width / 2, p.dy - 71 + _name.height);
      if (k < 1) {
        canvas.saveLayer(
          at & t.size,
          Paint()..color = Color.fromRGBO(0, 0, 0, k),
        );
      }
      t.paint(canvas, at);
      if (k < 1) canvas.restore();
    }
    if (layer) canvas.restore();
  }
}
