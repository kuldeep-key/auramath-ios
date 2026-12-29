import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show Alignment, LinearGradient;

import 'gfx.dart';
import 'house_sprite.dart';
import 'town_sprites.dart';
import 'tweens.dart';

// The building site: the mayor's house seen front-on against the sky,
// growing a piece at a time (the demo's `na`). Each piece is placed at the
// size the child answered, so a wall answered too tall stands too tall,
// with a soft gold band marking the gap to where it should reach.
class BuildSite {
  BuildSite(this.sprites, this.tweens) : house = HouseSprite(sprites, 'g', 24);

  final TownSprites sprites;
  final Tweens tweens;
  final HouseSprite house;

  bool visible = false;
  double alpha = 1;
  double _dim = 0; // 0: the house plain; 1: dimmed right back

  /// Dims the house behind a site check, and brings it back, gently.
  set dimmed(bool on) {
    final from = _dim, to = on ? 1.0 : 0.0;
    if (from == to) return;
    tweens.run(300, (e) => _dim = lerp(from, to, e));
  }

  Size screen = const Size(393, 852);

  HouseSpec built = const HouseSpec();
  ({double walls, double roof, double chimneyTop}) truth = (
    walls: 4,
    roof: 3,
    chimneyTop: 4,
  );
  double cx = 200, gy = 400, top = 90, half = 180;
  bool done = false;
  String? gapKey;
  bool gapShort = false;
  double? _puff;

  double _truth(String k) => switch (k) {
    'walls' => truth.walls,
    'roof' => truth.roof,
    _ => truth.chimneyTop,
  };

  /// Storeys per unit the child counts. A house in metres (walls up to 6)
  /// is drawn as it is; one counted in blocks (D-2026-12-24-07: walls of 37
  /// blocks) gets walls four storeys high and the rest in proportion, so it
  /// stays house-sized. [built] and [truth] keep the child's own numbers.
  double get _k => truth.walls > 6 ? 4 / truth.walls : 1;

  /// [built] at the house's drawing scale.
  HouseSpec get shown {
    final k = _k, b = built;
    if (k == 1) return b;
    double? s(double? v) => v == null ? null : v * k;
    return HouseSpec(
      walls: s(b.walls),
      roof: s(b.roof),
      chimneyTop: s(b.chimneyTop),
      done: b.done,
    );
  }

  void layout({double? cx, double? gy, double? top, double? half}) {
    this.cx = cx ?? this.cx;
    this.gy = gy ?? this.gy;
    this.top = top ?? this.top;
    this.half = half ?? this.half;
  }

  void markGap(String? key, bool short) {
    gapKey = key;
    gapShort = short;
  }

  double get _fit {
    final e = shown;
    final t =
        ((e.walls ?? truth.walls * _k) +
                math.max(e.roof ?? 0, (e.chimneyTop ?? 0) + 0.4) +
                1.2) *
            24 +
        30;
    final n = half / 93.6;
    return [
      done ? 2.0 : 1.25,
      n,
      math.max(0.5, (gy - top) / t),
    ].reduce(math.min);
  }

  void reset(({double walls, double roof, double chimneyTop}) t) {
    truth = t;
    built = const HouseSpec();
    gapKey = null;
    done = false;
    sprites.loadAll(house.keys(14));
  }

  /// Builds piece [key] at [size] — the child's answer, right or not —
  /// growing up with a little overshoot.
  Future<void> place(String key, double size) async {
    final n = _truth(key);
    final r = math.max(1.0, math.max(n * 0.35, math.min(n * 2.2, size)));
    final i = built[key] ?? 0;
    await tweens.run(700, (t) {
      built = built.set(key, lerp(i == 0 ? 0.05 : i, r, t));
    }, Ease.outBack);
    built = built.set(key, r);
    _puff = 0;
    tweens.run(500, (e) => _puff = e).then((_) => _puff = null);
  }

  /// The finished house steps forward to the middle of the screen.
  Future<void> showOff(double toCx, double toGy, double toTop) {
    final r = (cx: cx, gy: gy, top: top);
    done = true;
    half = screen.width / 2 - 14;
    return tweens.run(650, (i) {
      cx = lerp(r.cx, toCx, i);
      gy = lerp(r.gy, toGy, i);
      top = lerp(r.top, toTop, i);
    }, Ease.inOutCubic);
  }

  void render(Canvas canvas) {
    if (!visible || alpha <= 0) return;
    final w = screen.width, h = screen.height;
    final fade = alpha < 1;
    if (fade) {
      canvas.saveLayer(
        Offset.zero & screen,
        Paint()..color = Color.fromRGBO(0, 0, 0, alpha),
      );
    }
    final all = Offset.zero & screen;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF74C0FF), Color(0xFFAADCFF)],
        ).createShader(all),
    );
    // the hill
    final r = gy;
    final i = r - math.min(120.0, (r - top) * 0.45);
    final hill = Path()..moveTo(0, i + 18 * math.sin(0.8));
    for (var e = 8.0; e <= w + 8; e += 8) {
      hill.lineTo(e, i + 18 * math.sin(e * 0.009 + 0.8));
    }
    hill
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final hb = hill.getBounds();
    canvas.drawPath(
      hill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint(TownColors.meadow, 0.1), TownColors.grass],
        ).createShader(hb),
    );

    // the house, scaled to fit between the top bar and the question panel
    final e = _fit;
    final dim = _dim > 0;
    if (dim) {
      canvas.saveLayer(
        all,
        Paint()..color = Color.fromRGBO(0, 0, 0, lerp(1, 0.18, _dim)),
      );
    }
    canvas.save();
    canvas.translate(cx, gy);
    canvas.scale(e);
    house.draw(canvas, Offset.zero, shown, site: !done, done: done);
    _renderGap(canvas);
    final p = _puff;
    if (p != null) {
      for (var t = 0; t < 7; t++) {
        final n = (t / 7) * math.pi;
        canvas.drawCircle(
          Offset(
            math.cos(n) * (60 + p * 80) * (t.isOdd ? 1 : -1),
            -4 - math.sin(n) * p * 18,
          ),
          8 * (1 - p) + 2,
          flat(TownColors.white, 0.8 * (1 - p)),
        );
      }
    }
    canvas.restore();
    if (dim) canvas.restore();
    if (fade) canvas.restore();
  }

  void _renderGap(Canvas canvas) {
    final n = gapKey;
    final t = shown;
    if (n == null || t[n] == null) return;
    final e = _truth(n) * _k;
    final r = n == 'walls' ? 0.0 : (t.walls ?? 0);
    final roof = t.roof ?? 0;
    final i =
        -(r +
            (n == 'chimneyTop' ? math.max(t.chimneyTop!, roof * 0.6) : t[n]!)) *
        24;
    final a = -(r + (n == 'chimneyTop' ? math.max(e, roof * 0.6) : e)) * 24;
    final o = n == 'chimneyTop' ? 0.6 * 24 : -86.4;
    final s = n == 'chimneyTop' ? 2.3 * 24 : 86.4;
    final c = n == 'chimneyTop' ? -1.12 * 24 : 0.0;
    final l = math.min(i, a) + c, u = math.max(i, a) + c;
    final d = math.max(10.0, u - l);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o - 4, l - 4, s - o + 8, d + 8),
        const Radius.circular(16),
      ),
      flat(TownColors.butter, 0.25),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o, l, s - o, d),
        const Radius.circular(14),
      ),
      flat(TownColors.butter, gapShort ? 0.55 : 0.3),
    );
    final dash = flat(const Color(0xFFD99A00));
    for (var x = o + 8; x < s - 8; x += 14) {
      for (final y in [l - 1.5, l + d - 1.5]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 8, 3),
            const Radius.circular(1.5),
          ),
          dash,
        );
      }
    }
  }
}
