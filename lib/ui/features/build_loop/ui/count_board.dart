import 'package:flutter/material.dart';

import '../../../core/theme/farm_valley.dart';

// The farm valley kit's tap and count picture (Figma "Count block" 31:122,
// "Count row" 32:1485, and the "question, tap and count" screens): loose
// cubes and rods of ten on the green picture well. Drawn from the numbers
// the step's answer is checked against (QST-31), never from art.

/// A cube's or a rod's state in the kit: given (blue), to tap (green), an
/// empty place to fill (dashed), lit (butter, with a dot: counted), gone
/// (taken away).
enum CountState { given, toTap, empty, lit, gone }

/// The kit's sizes: L 28, M 22, S 17 points high; a cube is 28 wide.
enum CountSize { l, m, s }

double _h(CountSize s) => switch (s) {
  CountSize.l => 28,
  CountSize.m => 22,
  CountSize.s => 17,
};

double _lip(CountSize s) => switch (s) {
  CountSize.l => 3,
  CountSize.m => 2,
  CountSize.s => 1,
};

/// One piece: a cube ([units] 1) or a rod of ten ([units] 10).
class CountPiece extends StatelessWidget {
  const CountPiece({
    super.key,
    required this.state,
    this.size = CountSize.l,
    this.units = 1,
  });

  final CountState state;
  final CountSize size;
  final int units;

  static const _shadowLip = Color(0xFFD8C39C);
  static const _litTop = Color(0xFFFFE59A);
  static const _litEdge = Color(0xFF6E5034);
  static const _litLip = Color(0xFFD9A93A);
  static const _dot = Color(0xFF4A3016);

  /// A rod's width in the kit: 322 for ten (32 a cube, with its gaps).
  static double widthOf(int units) => units == 10 ? 322 : 28;

  @override
  Widget build(BuildContext context) {
    final h = _h(size), w = widthOf(units);
    final r = BorderRadius.circular(Fv.rMark);
    final BoxDecoration deco = switch (state) {
      CountState.given => BoxDecoration(
        color: Fv.blockGiven,
        borderRadius: r,
        border: Border.all(color: Fv.line, width: 1.5),
        boxShadow: [
          BoxShadow(color: _shadowLip, offset: Offset(0, _lip(size))),
        ],
      ),
      CountState.toTap => BoxDecoration(
        color: Fv.blockTap,
        borderRadius: r,
        border: Border.all(color: Fv.leafLip, width: 2.5),
        boxShadow: [
          BoxShadow(color: _shadowLip, offset: Offset(0, _lip(size))),
        ],
      ),
      CountState.empty => BoxDecoration(color: Fv.pictureWell, borderRadius: r),
      CountState.lit => BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_litTop, Fv.blockLit],
        ),
        borderRadius: r,
        border: Border.all(color: _litEdge, width: 2),
        boxShadow: [BoxShadow(color: _litLip, offset: Offset(0, _lip(size)))],
      ),
      CountState.gone => BoxDecoration(
        color: Fv.pictureWell,
        borderRadius: r,
        border: Border.all(color: Fv.line, width: 1.5),
      ),
    };
    Widget piece = Container(
      width: w,
      height: h,
      decoration: deco,
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _Marks(
          units: units,
          seams: state != CountState.lit && state != CountState.gone,
          dot: state == CountState.lit ? (size == CountSize.s ? 3 : 4) : 0,
        ),
      ),
    );
    if (state == CountState.empty) {
      piece = CustomPaint(
        foregroundPainter: _Dashed(r.topLeft.x),
        child: piece,
      );
    }
    return piece;
  }
}

/// A rod's seams (a cube every 32, the middle one thicker) and a lit
/// piece's dot.
class _Marks extends CustomPainter {
  const _Marks({required this.units, required this.seams, required this.dot});
  final int units;
  final bool seams;
  final double dot;

  @override
  void paint(Canvas c, Size s) {
    if (units > 1 && seams) {
      final thin = Paint()..color = Fv.line;
      for (var k = 1; k < units; k++) {
        final x = k * 32.0 - 5.25;
        final wide = k == units ~/ 2;
        c.drawRect(
          Rect.fromLTWH(x - (wide ? 1.25 : 0), 0, wide ? 4 : 1.5, s.height - 3),
          thin,
        );
      }
    }
    if (dot > 0) {
      c.drawCircle(
        Offset(s.width / 2, s.height / 2),
        dot,
        Paint()..color = CountPiece._dot,
      );
    }
  }

  @override
  bool shouldRepaint(_Marks o) =>
      o.units != units || o.seams != seams || o.dot != dot;
}

/// The dashed outline of an empty place.
class _Dashed extends CustomPainter {
  const _Dashed(this.radius);
  final double radius;

  @override
  void paint(Canvas c, Size s) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & s).deflate(1.25),
          Radius.circular(radius),
        ),
      );
    final p = Paint()
      ..color = Fv.leafLip
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        c.drawPath(m.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed o) => o.radius != radius;
}

/// A picture of rods of ten and loose cubes, each in its state.
class CountPicture {
  const CountPicture({this.tens = const [], this.ones = const []});

  /// [tens] rods and [ones] cubes, all [state].
  factory CountPicture.of(
    int tens,
    int ones, [
    CountState state = CountState.given,
  ]) => CountPicture(
    tens: List.filled(tens, state),
    ones: List.filled(ones, state),
  );

  final List<CountState> tens, ones;

  /// What the picture shows as a number, counting every piece that is
  /// there (not empty, not gone).
  int get value {
    bool here(CountState s) => s != CountState.empty && s != CountState.gone;
    return tens.where(here).length * 10 + ones.where(here).length;
  }

  String get described {
    bool here(CountState s) => s != CountState.empty && s != CountState.gone;
    final t = tens.where(here).length, o = ones.where(here).length;
    return [
      if (t > 0) '$t ${t == 1 ? 'ten' : 'tens'}',
      if (o > 0 || t == 0) '$o ${o == 1 ? 'one' : 'ones'}',
    ].join(' and ');
  }
}

/// The picture well with [picture] on it, rods on top, cubes below in
/// rows of ten (a wider gap after five), sized down to fit.
class CountBoard extends StatelessWidget {
  const CountBoard({super.key, required this.picture, this.label});
  final CountPicture picture;

  /// What the screen reader says (null: what the picture shows). Tap and
  /// count gives its own, because saying the count would give it away.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final rows = picture.tens.length + (picture.ones.length / 10).ceil();
    final size = rows <= 6
        ? CountSize.l
        : rows <= 9
        ? CountSize.m
        : CountSize.s;
    final gap = size == CountSize.s ? 4.0 : 6.0;
    Widget cubes(List<CountState> row) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < row.length; i++) ...[
          if (i > 0) SizedBox(width: i == 5 ? 10 : 4),
          CountPiece(state: row[i], size: size),
        ],
      ],
    );
    return Semantics(
      label: label ?? picture.described,
      excludeSemantics: true,
      child: Container(
        width: 345,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 18),
        decoration: BoxDecoration(
          color: Fv.pictureWell,
          borderRadius: BorderRadius.circular(Fv.rCard),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final t in picture.tens) ...[
                CountPiece(state: t, size: size, units: 10),
                SizedBox(height: gap),
              ],
              for (var i = 0; i < picture.ones.length; i += 10) ...[
                cubes(
                  picture.ones.sublist(
                    i,
                    (i + 10).clamp(0, picture.ones.length),
                  ),
                ),
                SizedBox(height: gap),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
