import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/voice.dart' show Reading;
import '../../../core/parts/speak_button.dart' show ReadAloud;
import '../data/town_content.dart';
import '../flow/town_ui.dart';
import 'site_check.dart' show DashedBorder;
import 'town_kit.dart';

// The lesson's furniture over a build: the top bar with the piece dots,
// the bar plate (the bar picture, drawn to scale from the problem's own
// numbers), the number bond on its little chalkboard, and the bottom
// panel with the question, the sentence frame, the fox's line and the
// answer controls.

String _nbsp(String s) =>
    s.replaceAllMapped(RegExp(r'(\d) (c?m)\b'), (m) => '${m[1]} ${m[2]}');

// ── top bar ──

class LessonTopBar extends StatelessWidget {
  const LessonTopBar({super.key, required this.ui});
  final TownUi ui;

  @override
  Widget build(BuildContext context) {
    final dots = <Widget>[];
    Widget dot(Color c, {bool ring = false}) => AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 14,
      height: 14,
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        boxShadow: ring
            ? const [BoxShadow(color: Color(0xFFCFDDFF), spreadRadius: 3)]
            : null,
      ),
    );
    Widget cart(bool now, bool done) => Container(
      width: 22,
      height: 22,
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        color: now
            ? const Color(0xFFDCE7FF)
            : done
            ? const Color(0xFFCFE9C2)
            : Tk.line,
        borderRadius: BorderRadius.circular(8),
        boxShadow: now
            ? const [BoxShadow(color: Color(0xFFCFDDFF), spreadRadius: 3)]
            : null,
      ),
      alignment: Alignment.center,
      child: const Text('🛒', style: TextStyle(fontSize: 13, height: 1)),
    );
    for (var n = 0; n < ui.topCount; n++) {
      if (ui.topCart == n) {
        dots.add(cart(ui.topCartNow, !ui.topCartNow && n <= ui.topNow));
      }
      dots.add(
        n < ui.topNow
            ? dot(const Color(0xFF74BB55))
            : n == ui.topNow && !ui.topCartNow
            ? dot(Tk.blueLip, ring: true)
            : dot(Tk.line),
      );
    }
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x1423263A), offset: Offset(0, 4)),
          BoxShadow(
            color: Color(0x1423263A),
            offset: Offset(0, 8),
            blurRadius: 18,
          ),
        ],
      ),
      child: Row(
        children: [
          if (ui.onBack != null)
            Transform.translate(
              offset: const Offset(-8, 0),
              child: Semantics(
                button: true,
                label: 'Back to town',
                child: GestureDetector(
                  onTap: ui.onBack,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F3FA),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '‹',
                      style: Tk.text(28, weight: FontWeight.w900, height: 1),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, ?current],
              ),
              child: Text(
                ui.topTitle,
                key: ValueKey(ui.topTitle),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Tk.text(20, weight: FontWeight.w900),
              ),
            ),
          ),
          ...dots,
        ],
      ),
    );
  }
}

// ── bar plate ──

const _barA = Color(0xFFFFC531);
const _barB = Color(0xFF8FB7FF);
const _barW = Color(0xFF7AD08A);
const _barD = Color(0xFFC9B2F2);

Widget _barLabel(String s, {double size = 17}) => FittedBox(
  fit: BoxFit.scaleDown,
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Text(
      _nbsp(s),
      maxLines: 1,
      style: Tk.text(size, weight: FontWeight.w900, height: 1),
    ),
  ),
);

Widget _qm({double top = 0}) => Transform.translate(
  offset: Offset(0, top),
  child: Container(
    width: 30,
    height: 30,
    decoration: const BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: Color(0x2E23263A),
          offset: Offset(0, 2),
          blurRadius: 6,
        ),
      ],
    ),
    alignment: Alignment.center,
    child: Text(
      '?',
      style: Tk.text(20, weight: FontWeight.w900, color: Tk.blueLip, height: 1),
    ),
  ),
);

/// This phone's "Patterns on the bars": the first bar striped and the
/// second dotted, as well as their colours, as the lesson's bars are.
class _Pattern extends CustomPainter {
  const _Pattern(this.dots);
  final bool dots;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final p = Paint()..color = const Color(0x40233A6B);
    if (dots) {
      for (var y = 5.0, row = 0; y < size.height + 4; y += 8, row++) {
        for (var x = row.isEven ? 4.0 : 9.0; x < size.width + 4; x += 10) {
          canvas.drawCircle(Offset(x, y), 1.9, p);
        }
      }
      return;
    }
    p.strokeWidth = 3;
    for (var x = -size.height; x < size.width + size.height; x += 10) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_Pattern old) => old.dots != dots;
}

class _Stripes extends CustomPainter {
  const _Stripes();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _barB);
    final p = Paint()
      ..color = const Color(0xFFA9C7FF)
      ..strokeWidth = 8;
    for (var x = -size.height; x < size.width + size.height; x += 22.6) {
      canvas.drawLine(
        Offset(x, size.height + 4),
        Offset(x + size.height + 8, -4),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class BarPlate extends StatelessWidget {
  const BarPlate({
    super.key,
    required this.view,
    required this.compact,
    this.patterns = false,
  });
  final PlateView view;
  final bool compact;

  /// Stripes on the first bar and dots on the second, as well as colours.
  final bool patterns;

  /// The pattern over a bar of class [cls], if it has one.
  CustomPainter? _over(String cls) => !patterns
      ? null
      : cls == 'a'
      ? const _Pattern(false)
      : cls.startsWith('b')
      ? const _Pattern(true)
      : null;

  /// The height the tallest bar may reach.
  static const double _barH = 132;

  /// What the plate is showing, as a word: it changes when the picture
  /// does (a new problem, an answer going in), so the change can fade.
  static String stateOf(PlateView v) => switch (v) {
    HousePlate() => '${v.problem.def.id}:${v.problem.slots}:${v.value}',
    ModelPlate() =>
      '${v.plate.sentence}:${v.plate.keys.map((k) => k.val).join(',')}',
  };

  /// How tall the plate lays out at full size.
  static double naturalHeight(PlateView v, bool compact) =>
      18 + 135 + (compact ? 0 : 10 + 3 * 24.0) + 8 + 34;

  @override
  Widget build(BuildContext context) {
    final v = view;
    final (cols, keys, sentence, done) = switch (v) {
      HousePlate() => _house(v),
      ModelPlate() => _model(v),
    };
    final bars = Container(
      height: _barH + 3,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFC9CEDA), width: 3)),
      ),
      child: cols,
    );
    Widget key(PlateKey k, double size) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(right: 7),
            decoration: BoxDecoration(
              color: switch (k.cls) {
                'a' => _barA,
                'b' => _barB,
                'd' => _barD,
                _ => _barW,
              },
              borderRadius: BorderRadius.circular(4),
            ),
            child: CustomPaint(painter: _over(k.cls)),
          ),
          // the label has all the room the value leaves
          Expanded(
            child: Text(
              k.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Tk.text(size, height: 1.2),
            ),
          ),
          if (k.val.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              _nbsp(k.val),
              style: Tk.text(size, weight: FontWeight.w900, height: 1.2),
            ),
          ],
        ],
      ),
    );
    final line = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: done ? const Color(0xFFEAF7E3) : Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          sentence,
          maxLines: 1,
          style: Tk.text(19, weight: FontWeight.w900, height: 1.3),
        ),
      ),
    );
    final decoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1A23263A),
          offset: Offset(0, 4),
          blurRadius: 14,
        ),
      ],
    );
    return Container(
      // with the key showing, room for its labels in full
      constraints: BoxConstraints(minWidth: 128, maxWidth: compact ? 160 : 214),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: decoration,
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            bars,
            if (!compact) ...[
              const SizedBox(height: 10),
              for (final k in keys) key(k, 16),
            ],
            const SizedBox(height: 8),
            line,
          ],
        ),
      ),
    );
  }

  static const _gloss = [
    BoxShadow(color: Color(0x14000000), offset: Offset(0, -4)),
  ];

  (Widget, List<PlateKey>, String, bool) _house(HousePlate v) {
    final t = v.problem;
    final n = t.parts[0], r = t.parts[1];
    final i = n.value + r.value;
    final a = t.unit;
    final o = (_barH * 0.74) / i;
    final s = n.value * o, c = r.value * o;
    bool fits(double h) => h >= 26;
    Widget part(Part p, double h, Color color, BorderRadius radius) => SizedBox(
      width: 46,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: radius,
              boxShadow: _gloss,
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _over(identical(p, n) ? 'a' : 'b'),
              child: Center(child: fits(h) ? _barLabel('${p.value} $a') : null),
            ),
          ),
          if (!fits(h))
            Positioned(
              left: 50,
              top: h / 2 - 9,
              child: Text(
                _nbsp('${p.value} $a'),
                style: Tk.text(15, weight: FontWeight.w900, height: 1.2),
              ),
            ),
        ],
      ),
    );
    final e = v.value;
    Widget whole;
    if (e == null) {
      whole = SizedBox(
        width: 46,
        height: 124,
        child: DashedBorder(
          color: const Color(0xFF9AA3B8),
          radius: 10,
          openTop: true,
          child: Align(alignment: Alignment.topCenter, child: _qm(top: -14)),
        ),
      );
    } else {
      final h = math.min(_barH, e * o);
      final lo = math.min(h, i * o), hi = math.max(h, i * o);
      whole = SizedBox(
        width: 46,
        height: _barH,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              width: 46,
              height: h,
              decoration: BoxDecoration(
                color: _barW,
                borderRadius: BorderRadius.circular(10),
                boxShadow: _gloss,
              ),
              alignment: Alignment.center,
              child: fits(h) ? _barLabel('$e $a') : null,
            ),
            if (e != i)
              Positioned(
                left: -4,
                right: -4,
                bottom: lo,
                height: math.max(6.0, math.min(_barH, hi) - lo),
                child: DashedBorder(
                  color: const Color(0xFFE0A100),
                  radius: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: e > i
                          ? const Color(0x4D7AD08A)
                          : const Color(0x99FFE08A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    final cols = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            part(
              r,
              c,
              _barB,
              const BorderRadius.vertical(
                top: Radius.circular(10),
                bottom: Radius.circular(4),
              ),
            ),
            const SizedBox(height: 2),
            part(
              n,
              s,
              _barA,
              const BorderRadius.vertical(
                top: Radius.circular(4),
                bottom: Radius.circular(10),
              ),
            ),
          ],
        ),
        const SizedBox(width: 38),
        whole,
      ],
    );
    return (
      cols,
      [
        PlateKey('a', n.label, fits(s) ? '' : '${n.value} $a'),
        PlateKey('b', r.label, fits(c) ? '' : '${r.value} $a'),
        PlateKey('w', t.wholeLabel, e == null ? '?' : '$e $a'),
      ],
      houseSentence(t, e == t.answer ? e : null),
      e == t.answer,
    );
  }

  (Widget, List<PlateKey>, String, bool) _model(ModelPlate v) {
    final p = v.plate;
    final o = (_barH * 0.8) / p.max;
    Widget seg(Seg e) {
      final h = math.max(14.0, e.v * o);
      final dashed = e.open
          ? const Color(0xFF9AA3B8)
          : e.cls == 'd dgap'
          ? const Color(0xFF9B7FE0)
          : null;
      final label = e.open
          ? null
          : e.blank
          ? ''
          : e.label ?? (h >= 26 ? '${e.v} ${v.unit}' : '');
      Widget box = ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: e.cls == 'b same' && !e.open && !patterns
            ? const CustomPaint(painter: _Stripes(), child: SizedBox.expand())
            : ColoredBox(
                color: e.open
                    ? const Color(0x99FFFFFF)
                    : switch (e.cls) {
                        'a' => _barA,
                        'b' || 'b same' => _barB,
                        'w' => _barW,
                        'd' => _barD,
                        _ => const Color(0x66C9B2F2),
                      },
                child: CustomPaint(
                  painter: e.open ? null : _over(e.cls),
                  child: const SizedBox.expand(),
                ),
              ),
      );
      if (dashed != null) {
        box = DashedBorder(color: dashed, radius: 6, child: box);
      }
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: SizedBox(
          width: 40,
          height: h,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: box),
              if (e.open)
                _qm()
              else if (label != null && label.isNotEmpty)
                _barLabel(label),
            ],
          ),
        ),
      );
    }

    final cols = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var c = 0; c < p.cols.length; c++) ...[
          if (c > 0) const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [for (final s in p.cols[c].reversed) seg(s)],
          ),
        ],
      ],
    );
    return (cols, p.keys, p.sentence, p.done);
  }
}

// ── number bond ──

class BondBoard extends StatefulWidget {
  const BondBoard({
    super.key,
    required this.parts,
    required this.whole,
    required this.mode,
  });
  final (int, int) parts;
  final int? whole;
  final String mode;

  @override
  State<BondBoard> createState() => _BondBoardState();
}

class _BondBoardState extends State<BondBoard>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        'Number bond: ${widget.whole ?? 'unknown'} on top, ${widget.parts.$1} and ${widget.parts.$2} below',
    child: AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => CustomPaint(
        size: const Size(134, 254),
        painter: _BondPainter(
          widget.parts,
          widget.whole,
          widget.mode == 'decide' || widget.mode == 'hint'
              ? 1 - 0.55 * _pulse.value
              : null,
        ),
      ),
    ),
  );
}

class _BondPainter extends CustomPainter {
  _BondPainter(this.parts, this.whole, this.ring);
  final (int, int) parts;
  final int? whole;
  final double? ring;

  static const _wood = Color(0xFFC08A55);
  static const _board = Color(0xFF2E4B45);
  static const _chalk = Color(0xFFF4F1E8);
  static const _ink = Color(0xFF23263A);

  void _text(
    Canvas c,
    String s,
    double x,
    double y,
    double size,
    Color color, [
    FontWeight w = FontWeight.w900,
  ]) {
    final t = TextPainter(
      text: TextSpan(
        text: s,
        style: Tk.text(size, weight: w, color: color, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    t.paint(c, Offset(x - t.width / 2, y - t.height * 0.78));
  }

  @override
  void paint(Canvas c, Size size) {
    RRect rr(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    final wood = Paint()..color = _wood;
    c.drawRRect(rr(30, 184, 9, 70, 4.5), wood);
    c.drawRRect(rr(95, 184, 9, 70, 4.5), wood);
    c.drawRRect(rr(0, 0, 134, 190, 18), wood);
    c.drawRRect(rr(8, 8, 118, 174, 12), Paint()..color = _board);
    final line = Paint()
      ..color = _chalk
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(67, 88), const Offset(38, 102), line);
    c.drawLine(const Offset(67, 88), const Offset(96, 102), line);
    if (ring != null) {
      c.drawCircle(
        const Offset(67, 58),
        35,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFF9CC0FF).withValues(alpha: ring!),
      );
    }
    void circle(double x, double y, double r, Color? fill, String s) {
      if (fill != null) {
        c.drawCircle(Offset(x, y), r, Paint()..color = fill);
        _text(c, s, x, y + 7, r > 25 ? 24 : 20, _ink);
      } else {
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = _chalk;
        final path = Path()
          ..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 13) {
            c.drawPath(m.extractPath(d, d + 7), p);
          }
        }
        _text(c, '?', x, y + 8, 24, _chalk);
      }
    }

    circle(
      67,
      58,
      30,
      whole == null ? null : const Color(0xFF7AD08A),
      '$whole',
    );
    circle(38, 124, 22, const Color(0xFFFFC531), '${parts.$1}');
    circle(96, 124, 22, const Color(0xFF8FB7FF), '${parts.$2}');
    _text(
      c,
      'whole on top',
      67,
      172,
      13,
      const Color(0xFFC9D8D3),
      FontWeight.w800,
    );
  }

  @override
  bool shouldRepaint(_BondPainter old) =>
      old.parts != parts || old.whole != whole || old.ring != ring;
}

// ── the bottom panel ──

class LessonPanel extends StatefulWidget {
  const LessonPanel({super.key, required this.ui, required this.safeBottom});
  final TownUi ui;
  final double safeBottom;

  @override
  State<LessonPanel> createState() => _LessonPanelState();
}

class _LessonPanelState extends State<LessonPanel> {
  bool _wasOn = false;

  @override
  Widget build(BuildContext context) {
    final ui = widget.ui;
    final safeBottom = widget.safeBottom;
    final small = MediaQuery.sizeOf(context).height < 700;
    // New content while the panel is on screen cross-fades. Content that
    // arrives as it comes back from out of sight is just there: nobody
    // should see the last question leaving on the way up.
    final outOfSight =
        !_wasOn &&
        DateTime.now().difference(ui.panelClosedAt).inMilliseconds > 300;
    _wasOn = ui.panelOn;
    final swap = Duration(milliseconds: outOfSight ? 0 : 220);
    return Container(
      padding: EdgeInsets.fromLTRB(16, 14, 16, safeBottom + 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F23263A),
            offset: Offset(0, -10),
            blurRadius: 30,
          ),
        ],
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        // what the panel holds changes in place (a question, a choice, the
        // worked steps): it cross-fades and the panel resizes, never a swap
        child: AnimatedSize(
          duration: Duration(milliseconds: outOfSight ? 1 : 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: swap,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: Column(
              key: ValueKey(
                '${ui.stripHidden ? '' : ui.stripText}|'
                '${ui.frameHidden ? '' : ui.frame.$1}|${ui.ctrls.runtimeType}',
              ),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!ui.stripHidden) ...[
                  _Strip(ui: ui, small: small),
                  const SizedBox(height: 10),
                ],
                if (!ui.frameHidden) ...[
                  _Frame(ui.frame, ui.frameValue, small),
                  const SizedBox(height: 10),
                ],
                // the fox's line comes and changes with a fade
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...previous, ?current],
                  ),
                  child: ui.coach.isEmpty
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          key: ValueKey(ui.coach),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _Coach(
                            ui.coach,
                            () => ui.say(ui.coach, asked: true),
                            small,
                          ),
                        ),
                ),
                _Controls(ui: ui, small: small),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame(this.frame, this.value, this.small);
  final (String, String) frame;
  final int? value;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final style = Tk.text(small ? 19 : 22, height: 1.2);
    final filled = value != null;
    final blank = Container(
      constraints: BoxConstraints(minWidth: small ? 52 : 64),
      height: small ? 40 : 48,
      margin: EdgeInsets.symmetric(horizontal: small ? 2 : 4),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: filled ? const Color(0xFFEAF7E3) : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: filled ? const Color(0xFF74BB55) : Tk.blueLip,
          width: 3,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        filled ? '$value' : '?',
        style: Tk.text(
          small ? 19 : 22,
          weight: FontWeight.w900,
          color: filled ? Tk.ink : Tk.blueLip,
          height: 1,
        ),
      ),
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: [
        Text('${frame.$1} ', style: style),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            blank,
            Text(' ${frame.$2}', style: style),
          ],
        ),
      ],
    );
  }
}

class _Coach extends StatelessWidget {
  const _Coach(this.text, this.onSpeak, this.small);
  final String text;
  final VoidCallback onSpeak;
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
    padding: small
        ? const EdgeInsets.fromLTRB(8, 6, 8, 6)
        : const EdgeInsets.fromLTRB(12, 10, 10, 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF6E6),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: small ? 30 : 40,
          height: small ? 30 : 40,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE3C2),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '🦊',
            style: TextStyle(fontSize: small ? 18 : 24, height: 1.1),
          ),
        ),
        SizedBox(width: small ? 8 : 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              _nbsp(text),
              style: Tk.text(small ? 15 : 18, height: small ? 1.25 : 1.3),
            ),
          ),
        ),
        SizedBox(width: small ? 8 : 10),
        SpeakKey(onTap: onSpeak, size: small ? 38 : 44),
      ],
    ),
  );
}

/// The question, with its key words in blue and each word lit as it is
/// read aloud; the big blue key reads it again.
class _Strip extends StatefulWidget {
  const _Strip({required this.ui, required this.small});
  final TownUi ui;
  final bool small;

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  int _seq = -1;
  int? _lit;
  Timer? _timer;
  late List<(String, bool)> _words; // word, is a key word

  /// The app's voice, when it can say that a line's clip has started and
  /// how long it is: the words are then lit in step with the sound.
  ValueListenable<Reading?>? _reading;

  /// Asked to read, the clip not started yet: nothing is lit until it is.
  bool _waiting = false;

  /// Lighting in step with a clip (not at the steady pace).
  bool _inStep = false;

  /// How long the voice may take to start before the words are lit at a
  /// steady pace by themselves (no voice today, or a slow one).
  static const _patience = Duration(milliseconds: 3500);

  @override
  void initState() {
    super.initState();
    _parse();
    _maybeRead();
  }

  @override
  void didUpdateWidget(_Strip old) {
    super.didUpdateWidget(old);
    _parse();
    _maybeRead();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reading = ReadAloud.maybeOf(context)?.reading;
    if (identical(reading, _reading)) return;
    _reading?.removeListener(_onReading);
    _reading = reading?..addListener(_onReading);
  }

  @override
  void dispose() {
    _reading?.removeListener(_onReading);
    _timer?.cancel();
    super.dispose();
  }

  void _parse() {
    final text = widget.ui.stripText;
    final marked = List<bool>.filled(text.length, false);
    final keys = widget.ui.stripWords.where((k) => k.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final k in keys) {
      final m = RegExp(
        '\\b${RegExp.escape(k)}\\b',
        caseSensitive: false,
      ).firstMatch(text);
      if (m == null) continue;
      if (marked.sublist(m.start, m.end).any((e) => e)) continue;
      marked.fillRange(m.start, m.end, true);
    }
    _words = [
      for (final m in RegExp(r'\S+').allMatches(text)) (m[0]!, marked[m.start]),
    ];
  }

  void _maybeRead() {
    if (_seq == widget.ui.readSeq) return;
    _seq = widget.ui.readSeq;
    _timer?.cancel();
    // Read aloud off: the question waits to be asked for
    if (!widget.ui.readAloud) {
      if (_lit != null || _waiting) {
        _waiting = false;
        _inStep = false;
        _lit = null;
      }
      return;
    }
    _timer = Timer(const Duration(milliseconds: 250), _read);
  }

  void _read() {
    if (!mounted) return;
    _timer?.cancel();
    widget.ui.say(widget.ui.stripText, asked: true);
    if (_reading == null) {
      // no voice that can say when it starts: a steady pace, from now
      _inStep = false;
      _step(0, 1);
      return;
    }
    // Nothing is lit until the sound starts. If it never does (no voice
    // today, or the server is slow), the words are lit at a steady pace.
    setState(() {
      _lit = null;
      _waiting = true;
      _inStep = false;
    });
    _timer = Timer(_patience, () {
      if (!mounted || !_waiting) return;
      _waiting = false;
      _step(0, 1);
    });
  }

  /// The voice started a clip, or stopped.
  void _onReading() {
    if (!mounted) return;
    final now = _reading?.value;
    if (now == null) {
      // the clip ended or was stopped: its words are no longer being read
      if (_inStep) {
        _timer?.cancel();
        _inStep = false;
        setState(() => _lit = null);
      }
      return;
    }
    if (now.text != widget.ui.stripText) {
      // Another line took the voice (a hint, the fox, "Take a break?"), so
      // this question is not the one being read: its words go dark, and
      // are not lit across somebody else's clip.
      if (_waiting || _lit != null) {
        _timer?.cancel();
        _waiting = false;
        _inStep = false;
        setState(() => _lit = null);
      }
      return;
    }
    // This question's own clip has started: straight away, or late, after
    // the steady pace had already begun. Either way the words start again
    // with the sound.
    _timer?.cancel();
    _waiting = false;
    _inStep = true;
    // The clip's own length, shared out over the words by their size: the
    // last word ends as the sound does.
    final steady = _words.fold<int>(0, (ms, w) => ms + _wordMs(w.$1));
    final length = now.length?.inMilliseconds;
    _step(
      0,
      length == null || length <= 0 || steady == 0 ? 1 : length / steady,
    );
  }

  static int _wordMs(String word) => 170 + word.length * 55;

  /// Lights word [i], then the next: at the steady reading pace, times
  /// [pace] (1 with no clip to keep in step with; else the clip's length
  /// over the steady pace's, so the two end together).
  void _step(int i, double pace) {
    _timer?.cancel();
    if (!mounted) return;
    if (i >= _words.length) {
      _inStep = false;
      setState(() => _lit = null);
      return;
    }
    setState(() => _lit = i);
    _timer = Timer(
      Duration(milliseconds: (_wordMs(_words[i].$1) * pace).round()),
      () => _step(i + 1, pace),
    );
  }

  @override
  Widget build(BuildContext context) {
    final small = widget.small;
    final size = small ? 20.0 : 22.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Pressable(
          onTap: _read,
          semanticLabel: 'Read it to me',
          builder: (context, down) => AnimatedScale(
            scale: _lit != null || _waiting ? 1.06 : 1,
            duration: const Duration(milliseconds: 400),
            child: Container(
              width: small ? 58 : 64,
              height: small ? 58 : 64,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(
                color: Tk.blue,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Tk.blueLip, offset: Offset(0, down ? 1 : 5)),
                ],
              ),
              child: const Icon(
                Icons.volume_up_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < _words.length; i++) ...[
                  TextSpan(
                    text: _words[i].$1,
                    style:
                        Tk.text(
                          size,
                          color: _words[i].$2 ? Tk.blueLip : Tk.ink,
                        ).copyWith(
                          backgroundColor: _lit == i
                              ? const Color(0xFFDCE7FF)
                              : null,
                        ),
                  ),
                  if (i < _words.length - 1) const TextSpan(text: ' '),
                ],
              ],
            ),
            style: Tk.text(size, height: (small ? 27 : 30) / size),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatefulWidget {
  const _Tile({
    super.key,
    required this.value,
    required this.unit,
    required this.last,
    required this.onPick,
    required this.small,
    this.big = false,
  });
  final int value;
  final String unit;
  final bool last, small;

  /// This phone's bigger keys.
  final bool big;
  final VoidCallback onPick;

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _picked = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final pressed = _picked || _down;
    return Semantics(
      button: true,
      label: '${widget.value} ${widget.unit}'.trim(),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          if (_picked) return;
          setState(() => _picked = true);
          HapticFeedback.selectionClick();
          Future<void>.delayed(const Duration(milliseconds: 160), () {
            widget.onPick();
            if (mounted) setState(() => _picked = false);
          });
        },
        child: Transform.translate(
          offset: Offset(0, pressed ? 4 : 0),
          child: Container(
            height: (widget.small ? 60.0 : 72.0) + (widget.big ? 16 : 0),
            margin: const EdgeInsets.only(bottom: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: pressed
                    ? Tk.blue
                    : widget.last
                    ? const Color(0xFF9AA3B8)
                    : Tk.line,
                width: pressed || widget.last ? 3 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD5DAE4),
                  offset: Offset(0, pressed ? 1 : 5),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${widget.value}'),
                      if (widget.unit.isNotEmpty)
                        TextSpan(
                          text: ' ${widget.unit}',
                          style: Tk.text(20, height: 1),
                        ),
                    ],
                  ),
                  style: Tk.text(
                    (widget.small ? 26.0 : 28.0) + (widget.big ? 8 : 0),
                    weight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.label, this.onTap);
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Tk.text(18, weight: FontWeight.w900, color: Tk.blueLip),
        ),
      ),
    ),
  );
}

class _Controls extends StatelessWidget {
  const _Controls({required this.ui, required this.small});
  final TownUi ui;
  final bool small;

  Widget _tiles(
    List<int> values,
    int? last,
    String unit,
    void Function(int) on,
  ) => Row(
    children: [
      for (var i = 0; i < values.length; i++) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(
          child: _Tile(
            key: ValueKey('tile-${values[i]}'),
            value: values[i],
            unit: unit,
            last: values[i] == last,
            small: small,
            big: ui.biggerKeys,
            onPick: () => on(values[i]),
          ),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = ui.ctrls;
    switch (c) {
      case NoCtrls():
        return const SizedBox.shrink();
      case TileCtrls():
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tiles(c.values, c.last, c.unit, c.onPick),
            const SizedBox(height: 1),
            _Quiet('✋ Help me', c.onHelp),
          ],
        );
      case AskCtrls():
        return _tiles(c.options, c.last, '', c.onPick);
      case SlotCtrls():
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Slot(c, ui.biggerKeys),
            const SizedBox(height: 1),
            _Quiet('✋ Help me', c.onHelp),
          ],
        );
      case WideCtrls():
        return TownBtn(c.label, onTap: c.onTap, wide: true);
      case StepCtrls():
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < c.steps.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: EdgeInsets.only(bottom: small ? 1 : 4),
                padding: small
                    ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
                    : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: i == c.now ? const Color(0xFFE6EFFF) : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _nbsp(c.steps[i]),
                  style: Tk.text(
                    small ? 16 : 18,
                    color: i > c.now ? const Color(0xFFA3A9B8) : Tk.ink,
                    height: small ? 1.22 : 1.3,
                  ),
                ),
              ),
            SizedBox(height: small ? 5 : 6),
            TownBtn(c.label, onTap: c.onNext, wide: true),
          ],
        );
      case TwoCtrls():
        return Row(
          children: [
            for (var i = 0; i < c.labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: TownBtn(
                  c.labels[i],
                  onTap: () => c.onPick(i),
                  kind: BtnKind.white,
                  tall: true,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ],
        );
      case WhyCtrls():
        Widget why(String key, Widget pic, String label) => Expanded(
          child: TownBtn(
            label,
            onTap: () => c.onPick(key),
            kind: BtnKind.white,
            minHeight: 84,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 28, child: Center(child: pic)),
                const SizedBox(height: 4),
                Text(label, style: Tk.text(17, height: 1.1)),
              ],
            ),
          ),
        );
        Widget e(String s) => Text(s, style: const TextStyle(fontSize: 24));
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                why('hopped', e('🐸'), 'Hopped on'),
                const SizedBox(width: 10),
                why(
                  'bond',
                  const CustomPaint(size: Size(28, 24), painter: _MiniBond()),
                  'Used the bond',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                why('knew', e('💡'), 'Just knew it'),
                const SizedBox(width: 10),
                why('counted', e('☝️'), 'Counted'),
              ],
            ),
            _Quiet('Skip', () => c.onPick(null)),
          ],
        );
    }
  }
}

class _MiniBond extends CustomPainter {
  const _MiniBond();
  @override
  void paint(Canvas c, Size size) {
    final l = Paint()
      ..color = const Color(0xFF2E4B45)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(14, 8), const Offset(8, 17), l);
    c.drawLine(const Offset(14, 8), const Offset(20, 17), l);
    c.drawCircle(
      const Offset(14, 6),
      5,
      Paint()..color = const Color(0xFF7AD08A),
    );
    c.drawCircle(
      const Offset(7, 18),
      4.5,
      Paint()..color = const Color(0xFFFFC531),
    );
    c.drawCircle(
      const Offset(21, 18),
      4.5,
      Paint()..color = const Color(0xFF8FB7FF),
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

/// Bands C–D type the answer: a number box, the unit, and Build.
class _Slot extends StatefulWidget {
  const _Slot(this.c, this.big);
  final SlotCtrls c;
  final bool big;

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  late final _text = TextEditingController(
    text: widget.c.start == null ? '' : '${widget.c.start}',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final has = _text.text.isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: widget.big ? 88 : 72,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Tk.blueLip, width: 3),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    label: 'Your answer in ${widget.c.unit}',
                    child: TextField(
                      controller: _text,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      style: Tk.text(
                        widget.big ? 38 : 30,
                        weight: FontWeight.w900,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                      ),
                      onChanged: (v) {
                        setState(() {});
                        widget.c.onType(v.isEmpty ? null : int.parse(v));
                      },
                    ),
                  ),
                ),
                Text(widget.c.unit, style: Tk.text(22, color: Tk.muted)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Opacity(
          opacity: has ? 1 : 0.55,
          child: TownBtn(
            widget.c.go,
            minHeight: widget.big ? 88 : 72,
            onTap: has ? () => widget.c.onBuild(int.parse(_text.text)) : null,
          ),
        ),
      ],
    );
  }
}
