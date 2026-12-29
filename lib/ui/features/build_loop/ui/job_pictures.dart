import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/farm_valley.dart';
import '../data/job_vis.dart';

// QST-10 / QST-31: the picture on a job question, ported from the farm valley
// demo's `Fo(vis, shown)`. The bond and the ten frames keep the demo's SVG
// coordinates (a viewBox scaled to the width); the rest are the demo's HTML
// pictures laid out with the same sizes, gaps and radii. Every picture is
// drawn from the question's own numbers. [shown] stands where the demo's `?`
// stands (a null number), so the picture can show the answer once it is in.

const _blue = Color(0xFF5B8CFF); // the demo's blue
const _blueLip = Color(0xFF1F4FD6);
const _edge = Color(0xFFCBD2E1); // the plaque's lip
const _sand = Color(0xFFF3D9A8);
const _sandLip = Color(0xFFC99A6B);

/// The picture for [vis]. An unknown kind draws nothing.
class JobPicture extends StatelessWidget {
  const JobPicture(this.vis, {super.key, this.shown});

  final JobVis vis;
  final int? shown;

  String get _q => shown?.toString() ?? '?';
  String _n(int? x) => x == null ? _q : '$x';

  @override
  Widget build(BuildContext context) {
    final (label, picture) = _build();
    if (picture == null) return const SizedBox.shrink();
    return Semantics(
      label: label,
      container: true,
      excludeSemantics: true,
      child: picture,
    );
  }

  (String, Widget?) _build() {
    switch (vis.k) {
      case 'bond':
        final parts = vis.l('parts') ?? const [];
        String part(int i) =>
            _n(i < parts.length ? (parts[i] as num?)?.toInt() : null);
        return ('number bond', _Bond(_n(vis.n('whole')), part(0), part(1), _q));
      case 'frame':
        final total = vis.n('total') ?? 10;
        final rows = math.max(1, total ~/ 10);
        return (
          rows == 1 ? 'ten frame' : '$rows ten frames',
          _Frames(vis.n('a') ?? 0, vis.n('b') ?? 0, rows),
        );
      case 'objects':
        return ('objects', _Objects(vis));
      case 'pv':
        return ('place value blocks', _PlaceValue(vis));
      case 'seq':
        return ('number pattern', _Seq(vis, _q));
      case 'column':
        return ('column sum', _Column(vis, shown));
      case 'bars':
        return ('bar model', _Bars(vis, _q));
      case 'word':
        return ('number in words', _Sign(vis.s('text') ?? ''));
      case 'chain':
        return ('number sentences', _Chain(vis));
      case 'array':
        return ('array of rows and columns', _ArrayPic(vis));
      case 'share':
        return ('things to share out', _Share(vis));
      case 'queue':
        return ('line of people', _Queue(vis));
      case 'towers':
        return ('towers to compare', _Towers(vis));
      case 'planks':
        return ('planks', _Planks(vis.n('n') ?? 0));
      case 'compare':
        return ('numbers to compare', _Compare(vis));
      case 'hidden':
        return (
          shown == null
              ? '${vis.n('showing')} showing and a rock'
              : '${vis.n('showing')} showing and $shown under the rock',
          _Hidden(vis, lifted: shown != null),
        );
      case 'graph':
        final each = vis.n('each') ?? 1;
        return (
          'picture graph, each picture stands for $each',
          _Graph(vis, each),
        );
    }
    return ('', null);
  }
}

TextStyle _ts(double size, {Color color = Fv.ink, double? height}) =>
    Fv.title.copyWith(fontSize: size, color: color, height: height ?? 1.1);

/// A flat block with a darker lip along its foot (the demo's inset shadow).
Widget _lipBlock(
  Color face,
  Color lip,
  double lipH,
  double radius, {
  double? w,
  double? h,
  Widget? child,
}) {
  final f = (h == null || h <= 0) ? 0.8 : 1 - lipH / h;
  return Container(
    width: w,
    height: h,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [face, face, lip, lip],
        stops: [0, f, f, 1],
      ),
    ),
    child: child,
  );
}

double _fit(BoxConstraints c, double max) =>
    c.maxWidth.isFinite ? math.min(c.maxWidth, max) : max;

// ---- number bond (SVG 260 x 190) -------------------------------------

class _Bond extends StatelessWidget {
  const _Bond(this.whole, this.a, this.b, this.shown);
  final String whole, a, b, shown;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = _fit(c, 300);
      return Align(
        heightFactor: 1,
        child: SizedBox(
          width: w,
          height: w * 190 / 260,
          child: CustomPaint(painter: _BondPainter(whole, a, b)),
        ),
      );
    },
  );
}

class _BondPainter extends CustomPainter {
  _BondPainter(this.whole, this.a, this.b);
  final String whole, a, b;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 260);
    canvas.drawPath(
      Path()
        ..moveTo(130, 52)
        ..lineTo(70, 140)
        ..moveTo(130, 52)
        ..lineTo(190, 140),
      Paint()
        ..color = const Color(0xFF9AA6C3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    _node(canvas, 130, 46, whole, true);
    _node(canvas, 70, 140, a, false);
    _node(canvas, 190, 140, b, false);
  }

  // A circle with a lip; a `?` (or a shown answer) is an empty dashed ring.
  void _node(Canvas canvas, double x, double y, String t, bool gold) {
    final lip = gold ? Fv.butterLip : _blueLip;
    final ask = t == '?';
    canvas.drawCircle(Offset(x, y + 4), 34, Paint()..color = lip);
    canvas.drawCircle(
      Offset(x, y),
      34,
      Paint()..color = ask ? Colors.white : (gold ? Fv.barFirst : _blue),
    );
    if (ask) {
      final ring = Path()
        ..addOval(Rect.fromCircle(center: Offset(x, y), radius: 34));
      for (final m in ring.computeMetrics()) {
        for (double d = 0; d < m.length; d += 14) {
          canvas.drawPath(
            m.extractPath(d, math.min(d + 8, m.length)),
            Paint()
              ..color = _blueLip
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4,
          );
        }
      }
    }
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: _ts(
          t.length > 3 ? 22 : 30,
          color: ask ? _blueLip : (gold ? Fv.ink : Colors.white),
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x - tp.width / 2, y + 1 - tp.height / 2));
  }

  @override
  bool shouldRepaint(_BondPainter o) =>
      o.whole != whole || o.a != a || o.b != b;
}

// ---- ten frames (SVG 220 x rows*112-12) ------------------------------

class _Frames extends StatelessWidget {
  const _Frames(this.a, this.b, this.rows);
  final int a, b, rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = _fit(c, 300);
      return Align(
        heightFactor: 1,
        child: SizedBox(
          width: w,
          height: w * (rows * 112 - 12) / 220,
          child: CustomPaint(painter: _FramePainter(a, b, rows)),
        ),
      );
    },
  );
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.a, this.b, this.rows);
  final int a, b, rows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 220);
    final fill = Paint();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFCFD8EA);
    for (var r = 0; r < rows; r++) {
      final dy = r * 112.0;
      fill.color = const Color(0xFFE7EDF9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(2, dy + 2, 216, 96),
          const Radius.circular(18),
        ),
        fill,
      );
      for (var n = 0; n < 10; n++) {
        final i = r * 10 + n;
        final x = 10.0 + n % 5 * 40, y = dy + 10 + (n ~/ 5) * 40;
        final cell = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 36, 36),
          const Radius.circular(10),
        );
        canvas.drawRRect(cell, fill..color = Colors.white);
        canvas.drawRRect(cell, edge);
        if (i < a + b) {
          final gold = i < a;
          canvas.drawCircle(
            Offset(x + 18, y + 20),
            13,
            fill..color = gold ? Fv.butterLip : _blueLip,
          );
          canvas.drawCircle(
            Offset(x + 18, y + 17),
            13,
            fill..color = gold ? Fv.barFirst : _blue,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter o) => o.a != a || o.b != b || o.rows != rows;
}

// ---- objects ----------------------------------------------------------

class _Objects extends StatelessWidget {
  const _Objects(this.vis);
  final JobVis vis;

  @override
  Widget build(BuildContext context) {
    final emoji = vis.s('emoji') ?? '';
    final groups = [
      for (final g in vis.l('groups') ?? const []) (g as num?)?.toInt() ?? 0,
    ];
    final cross = vis.n('cross');
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 18,
      children: [
        for (var g = 0; g < groups.length; g++)
          if (groups[g] > 0)
            Container(
              constraints: const BoxConstraints(maxWidth: 170),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xB3FFFFFF),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(color: Color(0x1423263A), offset: Offset(0, 4)),
                ],
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < groups[g]; i++)
                    _Obj(
                      emoji,
                      gone:
                          g == groups.length - 1 &&
                          cross != null &&
                          i >= groups[g] - cross,
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _Obj extends StatelessWidget {
  const _Obj(this.emoji, {required this.gone});
  final String emoji;
  final bool gone;

  @override
  Widget build(BuildContext context) {
    final t = Text(emoji, style: _ts(34, height: 1));
    if (!gone) return t;
    return Opacity(
      opacity: .35,
      child: Stack(
        alignment: Alignment.center,
        children: [
          t,
          Transform.rotate(
            angle: -math.pi / 6,
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5528A),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- place value ------------------------------------------------------

class _PlaceValue extends StatelessWidget {
  const _PlaceValue(this.vis);
  final JobVis vis;

  @override
  Widget build(BuildContext context) {
    final h = vis.n('hundreds') ?? 0,
        t = vis.n('tens') ?? 0,
        o = vis.n('ones') ?? 0;
    final wide = h > 0;
    final rodW = wide ? 10.0 : 14.0, rodH = wide ? 7.0 : 9.0;
    final cube = wide ? 14.0 : 18.0;
    Widget col(String title, Widget pieces, int count, {double? maxW}) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xCCFFFFFF),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(color: Color(0x1423263A), offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                Text(title, style: _ts(15, color: Fv.ink2)),
                Container(
                  constraints: BoxConstraints(
                    minHeight: 112,
                    maxWidth: maxW ?? double.infinity,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  alignment: Alignment.bottomCenter,
                  child: pieces,
                ),
                Text('$count', style: _ts(26)),
              ],
            ),
          ),
        );
    final rod = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 1,
      children: [
        for (var i = 0; i < 10; i++)
          _lipBlock(Fv.barFirst, Fv.butterLip, 2, 3, w: rodW, h: rodH),
      ],
    );
    final flat = Container(
      width: 30,
      height: 30,
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: const Color(0xFFC7843B),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        spacing: 1,
        children: [
          for (var i = 0; i < 10; i++)
            Expanded(
              child: Container(
                decoration: const BoxDecoration(color: Color(0xFFF1B567)),
              ),
            ),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: wide ? 360 : 330),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: wide ? 8 : 12,
          children: [
            if (wide)
              col(
                'Hundreds',
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 3,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [for (var i = 0; i < math.min(9, h); i++) flat],
                ),
                h,
                maxW: 120,
              ),
            col(
              'Tens',
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [for (var i = 0; i < math.min(9, t); i++) rod],
              ),
              t,
            ),
            col(
              'Ones',
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < math.min(19, o); i++)
                    _lipBlock(_blue, _blueLip, 3, 5, w: cube, h: cube),
                ],
              ),
              o,
              maxW: 120,
            ),
          ],
        ),
      ),
    );
  }
}

// ---- plaques: seq and compare -----------------------------------------

class _Plaque extends StatelessWidget {
  const _Plaque(this.child, {this.ask = false, this.minWidth = 64});
  final Widget child;
  final bool ask;
  final double minWidth;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minWidth: minWidth),
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
    decoration: BoxDecoration(
      color: ask ? const Color(0xFFEEF3FF) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: ask ? Border.all(color: _blue, width: 3) : null,
      boxShadow: [
        BoxShadow(
          color: ask ? const Color(0xFFC6D6FB) : _edge,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class _Seq extends StatelessWidget {
  const _Seq(this.vis, this.q);
  final JobVis vis;
  final String q;

  @override
  Widget build(BuildContext context) {
    final icon = vis.s('icon');
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final it in vis.l('items') ?? const [])
          _Plaque(
            ask: it == null,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Text(icon, style: _ts(18)),
                Text(
                  '${it ?? q}',
                  style: _ts(26, color: it == null ? _blueLip : Fv.ink),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Compare extends StatelessWidget {
  const _Compare(this.vis);
  final JobVis vis;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final it in vis.l('items') ?? const [])
        _Plaque(
          minWidth: 96,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(it as Map?)?['who'] ?? ''}',
                style: _ts(13, color: Fv.ink2),
              ),
              Text('${it?['n'] ?? ''}', style: _ts(32)),
            ],
          ),
        ),
    ],
  );
}

// ---- column sum -------------------------------------------------------

class _Column extends StatelessWidget {
  const _Column(this.vis, this.shown);
  final JobVis vis;
  final int? shown;

  @override
  Widget build(BuildContext context) {
    final a = vis.n('a') ?? 0, b = vis.n('b') ?? 0, op = vis.s('op') ?? '';
    // QST-19 missing digits: the sum is shown and one digit of a or b,
    // named by `gap` ("a0" is a's first digit), is the "?"
    final sum = vis.n('sum'), gap = vis.s('gap');
    // as many places as the longest number, the typed answer included
    final r = [a, b, ?sum, ?shown].map((n) => '$n'.length).reduce(math.max);
    const names = ['Ten thousands', 'Thousands', 'Hundreds', 'Tens', 'Ones'];
    final heads = [
      for (var p = r - 1; p >= 0; p--) p < names.length ? names[4 - p] : '',
    ];
    // five 58-wide places overflow a phone, so the cells narrow past three
    final w = r <= 3 ? 58.0 : 50.0;
    Widget cell(String t, {double size = 34, Color color = Fv.ink}) => SizedBox(
      width: w,
      child: Text(
        t,
        textAlign: TextAlign.center,
        style: _ts(size, color: color),
      ),
    );
    Widget row(List<Widget> cells, {String lead = ''}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 30,
          child: Text(
            lead,
            textAlign: TextAlign.center,
            style: _ts(34, color: _blueLip),
          ),
        ),
        ...cells,
      ],
    );
    List<Widget> digits(int n, [String row = '']) {
      final s = '$n'.padLeft(r);
      final lead = r - '$n'.length;
      return [
        for (final (i, ch) in s.split('').indexed)
          gap == '$row${i - lead}'
              ? cell('?', color: _blueLip)
              : cell(ch.trim()),
      ];
    }

    final ans = sum != null
        ? digits(sum)
        : shown == null
        ? [for (var i = 0; i < r; i++) cell('?', color: _blueLip)]
        : [for (final ch in '$shown'.padLeft(r).split('')) cell(ch.trim())];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: _edge, offset: Offset(0, 5))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row([for (final h in heads) cell(h, size: 11, color: Fv.ink2)]),
          row(digits(a, 'a')),
          row(digits(b, 'b'), lead: op),
          Container(
            height: 4,
            width: w * r,
            margin: const EdgeInsets.fromLTRB(30, 4, 0, 4),
            decoration: BoxDecoration(
              color: Fv.ink,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          row(ans),
        ],
      ),
    );
  }
}

// ---- bar model --------------------------------------------------------

class _Bars extends StatelessWidget {
  const _Bars(this.vis, this.q);
  final JobVis vis;
  final String q;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final r in vis.l('rows') ?? const [])
        (r as Map).cast<String, Object?>(),
    ];
    num? numOf(Object? x) => x as num?;
    final hasTotal = vis.v.containsKey('total');
    final total = numOf(vis.v['total']);
    final values = [for (final r in rows) numOf(r['value']) ?? 0];
    final sum = values.fold<num>(0, (x, y) => x + y);
    final longest = [
      for (final r in rows) numOf(r['value']) ?? numOf(r['len']) ?? 0,
      total ?? 0,
      1,
    ].reduce(math.max);
    final o = total ?? (hasTotal ? sum : longest);
    const fills = [
      (Fv.barFirst, Fv.butterLip),
      (Color(0xFF8FB2FF), _blue),
      (Color(0xFF9FDDB0), Color(0xFF5FB877)),
    ];
    Widget line(String label, Widget track) => Row(
      spacing: 8,
      children: [
        SizedBox(
          width: 74,
          child: Text(label, textAlign: TextAlign.right, style: _ts(14)),
        ),
        Expanded(child: SizedBox(height: 44, child: track)),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: Column(
        spacing: 10,
        children: [
          for (var i = 0; i < rows.length; i++)
            () {
              final r = rows[i];
              final v = numOf(r['value']);
              final s =
                  v ??
                  numOf(r['len']) ??
                  (total == null ? longest / 2 : total - sum);
              final frac = math.max(14, s / (o == 0 ? 1 : o) * 100) / 100;
              final (face, lip) = fills[i % 3];
              return line(
                '${r['label'] ?? ''}',
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: math.min(1, frac).toDouble(),
                    child: v == null
                        ? Container(
                            alignment: Alignment.center,
                            constraints: const BoxConstraints(minWidth: 44),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF3FF),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _blue, width: 3),
                            ),
                            child: Text(q, style: _ts(19, color: _blueLip)),
                          )
                        : _lipBlock(
                            face,
                            lip,
                            5,
                            14,
                            h: 44,
                            child: Text('$v', style: _ts(19)),
                          ),
                  ),
                ),
              );
            }(),
          if (hasTotal)
            line(
              'in all',
              Center(
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Fv.ink, width: 3),
                  ),
                  child: Text(total == null ? q : '$total', style: _ts(19)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---- word, chain, array, share ----------------------------------------

class _Sign extends StatelessWidget {
  const _Sign(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      decoration: BoxDecoration(
        color: _sand,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: _sandLip, offset: Offset(0, 6))],
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: _ts(26, height: 1.2),
      ),
    ),
  );
}

class _Chain extends StatelessWidget {
  const _Chain(this.vis);
  final JobVis vis;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      for (final l in vis.l('lines') ?? const [])
        Text('$l', textAlign: TextAlign.center, style: _ts(24)),
    ],
  );
}

class _ArrayPic extends StatelessWidget {
  const _ArrayPic(this.vis);
  final JobVis vis;

  @override
  Widget build(BuildContext context) {
    final rows = vis.n('rows') ?? 0, cols = math.max(1, vis.n('cols') ?? 1);
    final emoji = vis.s('emoji') ?? '';
    final size = math.min(24.0, 260 / cols - 4);
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xBFFFFFFF),
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(color: Color(0x1423263A), offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              for (var r = 0; r < rows; r++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 3,
                  children: [
                    for (var c = 0; c < cols; c++)
                      Text(emoji, style: _ts(size, height: 1.05)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Share extends StatelessWidget {
  const _Share(this.vis);
  final JobVis vis;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: _edge, offset: Offset(0, 5))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(vis.s('emoji') ?? '', style: _ts(30)),
            Text('${vis.n('total') ?? ''}', style: _ts(32)),
          ],
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < math.min(10, vis.n('groups') ?? 0); i++)
              _lipBlock(
                _sand,
                _sandLip,
                5,
                12,
                w: 44,
                h: 40,
                child: Text(
                  '?',
                  style: _ts(16, color: const Color(0xFF7A5530)),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

// ---- queue (the demo's cart, path and townsfolk art are drawn here) ---

class _Queue extends StatelessWidget {
  const _Queue(this.vis);
  final JobVis vis;

  static const _faces = [
    Color(0xFFF26B5B),
    _blue,
    Color(0xFF46B864),
    Fv.barFirst,
    Color(0xFFB57EDC),
  ];

  Widget _chip(String t, Color face, Color lip) => Container(
    margin: const EdgeInsets.only(bottom: 24),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: face,
      borderRadius: BorderRadius.circular(9),
      boxShadow: [BoxShadow(color: lip, offset: const Offset(0, 2))],
    ),
    child: Text(t, style: _ts(12, color: Colors.white)),
  );

  @override
  Widget build(BuildContext context) {
    final names = [for (final n in vis.l('names') ?? const []) '$n'];
    final gone = vis.n('gone'), mark = vis.n('mark');
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Stack(
            children: [
              Positioned(
                left: 60,
                right: 8,
                bottom: 30,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EEFC),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE3EC),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFF0B9CB),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text('🍦', style: _ts(34, height: 1)),
                      ),
                      _chip('Front', _blue, _blueLip),
                    ],
                  ),
                  for (var i = 0; i < names.length; i++)
                    Opacity(
                      opacity: gone == i ? .35 : 1,
                      child: SizedBox(
                        width: 50,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _faces[i % _faces.length],
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                names[i].isEmpty
                                    ? ''
                                    : names[i][0].toUpperCase(),
                                style: _ts(
                                  24,
                                  color: i % _faces.length == 3
                                      ? Fv.ink
                                      : Colors.white,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: mark == i
                                    ? const Color(0xFFFFC531)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xFFD6DCEA),
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                names[i],
                                maxLines: 1,
                                overflow: TextOverflow.visible,
                                softWrap: false,
                                style: _ts(13).copyWith(
                                  decoration: gone == i
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  _chip(
                    'Back',
                    const Color(0xFF8A90A6),
                    const Color(0xFF6A7086),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- towers and planks -------------------------------------------------

class _Towers extends StatelessWidget {
  const _Towers(this.vis);
  final JobVis vis;

  static const _colors = [
    Color(0xFFF26B5B),
    _blue,
    Color(0xFF46B864),
    Color(0xFFFFC531),
  ];

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final i in vis.l('items') ?? const [])
        (i as Map).cast<String, Object?>(),
    ];
    final hs = [for (final i in items) (i['h'] as num?)?.toInt() ?? 0];
    final tallest = hs.fold<int>(1, math.max);
    final unit = vis.s('unit');
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 26,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8A93B5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 22,
                children: [
                  for (var i = 0; i < items.length; i++)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        SizedBox(
                          width: 54,
                          height: 150 * hs[i] / tallest,
                          child: unit != null
                              ? _lipBlock(
                                  _colors[i % 4],
                                  Color.alphaBlend(
                                    const Color(0x24000000),
                                    _colors[i % 4],
                                  ),
                                  5,
                                  12,
                                  child: Text(
                                    '${hs[i]} $unit',
                                    textAlign: TextAlign.center,
                                    style: _ts(
                                      16,
                                      color: const Color(0xFF1E2340),
                                    ),
                                  ),
                                )
                              : Column(
                                  verticalDirection: VerticalDirection.up,
                                  spacing: 3,
                                  children: [
                                    for (var k = 0; k < hs[i]; k++)
                                      Expanded(
                                        child: _lipBlock(
                                          _colors[i % 4],
                                          Color.alphaBlend(
                                            const Color(0x24000000),
                                            _colors[i % 4],
                                          ),
                                          4,
                                          8,
                                          h: 20,
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                        Text('${items[i]['label'] ?? ''}', style: _ts(14)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Planks extends StatelessWidget {
  const _Planks(this.n);
  final int n;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 3,
    runSpacing: 3,
    children: [
      for (var i = 0; i < n; i++)
        Container(
          width: 30,
          height: 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFE4A766), Color(0xFFC9823F)],
            ),
          ),
        ),
    ],
  );
}

/// QST-29: a picture graph (6.8.1): two rows of at most 10 pictures, each
/// standing for [each] (1 or 10), with its key. Not in the demo: drawn in
/// the kit's style, 32 pt a picture (6.4.3).
class _Graph extends StatelessWidget {
  const _Graph(this.vis, this.each);
  final JobVis vis;
  final int each;

  @override
  Widget build(BuildContext context) {
    final emoji = vis.s('emoji') ?? '🍋';
    final rows = [
      for (final r in vis.l('rows') ?? const [])
        (r as Map).cast<String, Object?>(),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: _edge, offset: Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 86,
                    child: Text(
                      r['label'] as String? ?? '',
                      style: _ts(15, color: Fv.ink2),
                    ),
                  ),
                  // ten cells a row, so every picture is the same size and
                  // the rows line up (6.4.3)
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final cell = c.maxWidth / 10;
                        return Row(
                          children: [
                            for (
                              var k = 0;
                              k < ((r['value'] as num?)?.toInt() ?? 0) ~/ each;
                              k++
                            )
                              SizedBox(
                                width: cell,
                                height: math.min(cell, 32),
                                child: FittedBox(child: Text(emoji)),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 10, color: _edge),
          Text('Each $emoji stands for $each.', style: _ts(15)),
        ],
      ),
    );
  }
}

/// QST-28 "Hidden amount" (6.8.1): the part showing, and a rock over the
/// rest; the rock lifts only once the answer is in.
class _Hidden extends StatelessWidget {
  const _Hidden(this.vis, {required this.lifted});
  final JobVis vis;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final emoji = vis.s('emoji') ?? '🐚';
    final showing = vis.n('showing') ?? 0, hidden = vis.n('hidden') ?? 0;
    Widget group(Widget child) => Container(
      constraints: const BoxConstraints(maxWidth: 190),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xB3FFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 18,
      runSpacing: 12,
      children: [
        group(
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var i = 0; i < showing; i++) _Obj(emoji, gone: false),
            ],
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: lifted
              ? group(
                  Wrap(
                    key: const ValueKey('lifted'),
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (var i = 0; i < hidden; i++) _Obj(emoji, gone: false),
                    ],
                  ),
                )
              : Text(
                  '🪨',
                  key: const ValueKey('rock'),
                  style: _ts(72, height: 1),
                ),
        ),
      ],
    );
  }
}
