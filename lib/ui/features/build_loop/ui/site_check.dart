import 'package:flutter/material.dart';

import '../game/town_sprites.dart';
import 'town_kit.dart';

// Site checks: readying the materials before a piece is built. Three
// kinds, all about tens and ones with countable things — which cart of
// bricks holds more, which number goes on the next planting peg, and
// sorting planks into bundles of ten and loose ones.

Widget _prop(
  TownSprites sprites,
  String key, {
  double? width,
  double? height,
}) => Image.asset(
  sprites.assetPath(key),
  width: width,
  height: height,
  fit: BoxFit.contain,
  excludeFromSemantics: true,
);

// ── which cart holds more ──

class CartsModel extends ChangeNotifier {
  CartsModel(this.carts);
  final List<int> carts;
  int? chosen, rolled;

  /// The carts given a place so far, first place first (ordering only).
  final order = <int>[];

  /// Gives cart [v] the next place, or takes its place back.
  void place(int v) {
    order.contains(v) ? order.remove(v) : order.add(v);
    notifyListeners();
  }

  void show(List<int> right) {
    order
      ..clear()
      ..addAll(right);
    notifyListeners();
  }

  void clear() {
    order.clear();
    notifyListeners();
  }

  void choose(int? v) {
    chosen = v;
    notifyListeners();
  }

  void roll(int v) {
    rolled = v;
    notifyListeners();
  }
}

class CartsScene extends StatelessWidget {
  const CartsScene({
    super.key,
    required this.model,
    required this.sprites,
    required this.onPick,
  });
  final CartsModel model;
  final TownSprites sprites;
  final void Function(int) onPick;

  Widget _cart(int n) {
    final key = sprites.has('cart-$n') ? 'cart-$n' : 'cart-empty';
    final at = model.order.indexOf(n);
    return Flexible(
      // each cart has room by how long it is, so all are drawn at one
      // scale: more bricks never look like fewer
      flex: (sprites.meta(key)?.w ?? 1).round(),
      child: Semantics(
        button: true,
        label: at < 0
            ? 'The cart with $n bricks'
            : 'The cart with $n bricks, number ${at + 1}',
        child: GestureDetector(
          onTap: () => onPick(n),
          child: AnimatedSlide(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            offset: Offset(
              model.rolled == n ? 0.08 : 0,
              model.chosen == n || at >= 0 ? -0.04 : 0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 62,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: 46,
                        child: Container(
                          width: 8,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFF93683F),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Container(
                        width: 80,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF6E6),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFD8C7A8),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$n',
                          style: Tk.text(
                            26,
                            weight: FontWeight.w900,
                            color: const Color(0xFF3B2F25),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 150),
                  child: _prop(sprites, key),
                ),
                if (model.carts.length > 2) _place(at),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The place a cart has been given: a number that grows in under it.
  Widget _place(int at) => SizedBox(
    height: 44,
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, t) => ScaleTransition(
        scale: t,
        child: FadeTransition(opacity: t, child: child),
      ),
      child: at < 0
          ? const SizedBox.shrink()
          : Container(
              key: ValueKey(at),
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Tk.blue,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${at + 1}',
                style: Tk.text(
                  22,
                  weight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // (an empty cart has no stacks to speak of)
        if (model.carts.every((n) => sprites.has('cart-$n')))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xE0FFFFFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text('Each stack is 10 bricks.', style: Tk.text(18)),
          ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (k, n) in model.carts.indexed) ...[
              if (k > 0) const SizedBox(width: 12),
              _cart(n),
            ],
          ],
        ),
      ],
    ),
  );
}

// ── the next planting peg ──

class PegsModel extends ChangeNotifier {
  PegsModel(this.givens);
  final List<int> givens;
  int? dropped;
  bool good = false;

  void drop(int v, {required bool good}) {
    dropped = v;
    this.good = good;
    notifyListeners();
  }

  void clear() {
    dropped = null;
    good = false;
    notifyListeners();
  }
}

class PegsScene extends StatelessWidget {
  const PegsScene({super.key, required this.model, required this.sprites});
  final PegsModel model;
  final TownSprites sprites;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth * 0.19).clamp(0.0, 84.0);
        final h = w * 150 / 84;
        final font = (box.maxWidth * 0.054).clamp(17.0, 24.0);
        Widget number(String s) => Positioned(
          top: h * 0.37,
          left: 0,
          right: 0,
          child: Text(
            s,
            textAlign: TextAlign.center,
            style: Tk.text(
              font,
              weight: FontWeight.w900,
              color: const Color(0xFF3B2F25),
              height: 1.1,
            ),
          ),
        );
        final d = model.dropped;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final g in model.givens)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    children: [
                      _prop(sprites, 'peg', width: w),
                      number('$g'),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                offset: Offset(0, model.good ? 8 / h : 0),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    children: [
                      _prop(sprites, 'peg-blank', width: w),
                      Positioned(
                        top: h * 0.37,
                        left: w * 0.16,
                        right: w * 0.16,
                        child: AnimatedSlide(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutBack,
                          offset: Offset(0, d == null ? -1 : 0),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity: d == null ? 0 : 1,
                            child: Transform.rotate(
                              angle: d != null && !model.good ? -0.21 : 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF6E6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  d == null ? '' : '$d',
                                  style: Tk.text(
                                    font,
                                    weight: FontWeight.w900,
                                    color: const Color(0xFF3B2F25),
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

// ── planks into tens and ones ──

class PlankItem {
  PlankItem(this.ten);
  final bool ten;
  bool placed = false;
  int nope = 0;
}

class PlanksModel extends ChangeNotifier {
  PlanksModel(int tens, int ones, this._onSorted, this._say)
    : items = [
        for (var i = 0; i < tens; i++) PlankItem(true),
        for (var i = 0; i < ones; i++) PlankItem(false),
      ];
  final List<PlankItem> items;
  final VoidCallback _onSorted;
  final void Function(String) _say;
  bool _told = false;

  /// After sorting: the frame asks for the total.
  bool asking = false;
  int? totalShown;
  bool totalDone = false;

  int get tens => items.where((e) => e.ten).length;
  int get ones => items.where((e) => !e.ten).length;
  int get tensPlaced => items.where((e) => e.ten && e.placed).length;
  int get onesPlaced => items.where((e) => !e.ten && e.placed).length;

  void _drop(PlankItem it, bool onTens) {
    if (it.ten == onTens) {
      it.placed = true;
      notifyListeners();
      if (items.every((e) => e.placed)) _onSorted();
    } else {
      it.nope++;
      notifyListeners();
      if (!_told) {
        _told = true;
        _say(
          it.ten
              ? 'That is a bundle of ten. It goes in Tens.'
              : 'That is one plank. It goes in Ones.',
        );
      }
    }
  }

  void askTotal() {
    asking = true;
    notifyListeners();
  }

  void total(int? v, {required bool done}) {
    totalShown = v;
    totalDone = done;
    notifyListeners();
  }
}

class PlanksScene extends StatefulWidget {
  const PlanksScene({super.key, required this.model, required this.sprites});
  final PlanksModel model;
  final TownSprites sprites;

  @override
  State<PlanksScene> createState() => _PlanksSceneState();
}

class _PlanksSceneState extends State<PlanksScene> {
  final _tensKey = GlobalKey(), _onesKey = GlobalKey();

  bool _inside(GlobalKey k, Offset global) {
    final box = k.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return false;
    return (box.localToGlobal(Offset.zero) & box.size).contains(global);
  }

  void _dropped(PlankItem it, Offset global) {
    if (_inside(_tensKey, global)) {
      widget.model._drop(it, true);
    } else if (_inside(_onesKey, global)) {
      widget.model._drop(it, false);
    }
  }

  Widget _blank(String s, {bool done = false, double minW = 48}) => Container(
    constraints: BoxConstraints(minWidth: minW),
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    margin: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(
      color: done ? const Color(0xFFEAF7E3) : null,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: done ? const Color(0xFF74BB55) : Tk.blueLip,
        width: 3,
      ),
    ),
    alignment: Alignment.center,
    child: Text(s, style: Tk.text(20, weight: FontWeight.w900, height: 1)),
  );

  Widget _zone(GlobalKey key, String title, bool tens) {
    final m = widget.model;
    final n = tens ? m.tensPlaced : m.onesPlaced;
    return Flexible(
      child: Container(
        key: key,
        width: 164,
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xE0FFFFFF),
          borderRadius: BorderRadius.circular(18),
        ),
        foregroundDecoration: const _Dashed(Color(0xFF9AA3B8), 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Tk.text(18, weight: FontWeight.w900)),
            const SizedBox(height: 2),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 2,
              runSpacing: 2,
              children: [
                for (var i = 0; i < n; i++)
                  _prop(
                    widget.sprites,
                    tens ? 'bundle10' : 'plank',
                    width: tens ? 58 : 46,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) {
      final m = widget.model;
      final cw = (MediaQuery.sizeOf(context).width * 0.78).clamp(0.0, 296.0);
      final meta = widget.sprites.meta('cart-empty');
      final ch = meta == null ? cw * 0.45 : cw * meta.h / meta.w;
      final style = Tk.text(20, height: 1);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _zone(_tensKey, 'Tens', true),
              const SizedBox(width: 12),
              _zone(_onesKey, 'Ones', false),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xEBFFFFFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: m.asking
                    ? [
                        _blank('${m.tens}', done: true),
                        Text('tens and', style: style),
                        _blank('${m.ones}', done: true),
                        Text('ones is', style: style),
                        _blank(
                          m.totalShown == null ? '?' : '${m.totalShown}',
                          done: m.totalDone,
                        ),
                        Text('planks', style: style),
                      ]
                    : [
                        _blank('${m.tensPlaced}'),
                        Text('tens and', style: style),
                        _blank('${m.onesPlaced}'),
                        Text('ones', style: style),
                      ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: cw,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                _prop(widget.sprites, 'cart-empty', width: cw),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    cw * 0.07,
                    0,
                    cw * 0.07,
                    cw * 0.272,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: ch * 0.4),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      verticalDirection: VerticalDirection.up,
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        for (final it in m.items)
                          if (!it.placed)
                            _Draggable(
                              key: ValueKey(
                                'plank-${it.ten ? 'ten' : 'one'}-${m.items.indexOf(it)}',
                              ),
                              nope: it.nope,
                              onDrop: (g) => _dropped(it, g),
                              child: _prop(
                                widget.sprites,
                                it.ten ? 'bundle10' : 'plank',
                                width: it.ten ? 66 : 54,
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// Something the child drags with a finger; springs back when let go, and
/// shakes its head when [nope] bumps.
class _Draggable extends StatefulWidget {
  const _Draggable({
    super.key,
    required this.child,
    required this.onDrop,
    required this.nope,
  });
  final Widget child;
  final void Function(Offset global) onDrop;
  final int nope;

  @override
  State<_Draggable> createState() => _DraggableState();
}

class _DraggableState extends State<_Draggable>
    with SingleTickerProviderStateMixin {
  Offset _at = Offset.zero;
  Offset _last = Offset.zero;
  bool _drag = false;
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(_Draggable old) {
    super.didUpdateWidget(old);
    if (old.nope != widget.nope) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onPanStart: (d) => setState(() {
      _drag = true;
      _last = d.globalPosition;
    }),
    onPanUpdate: (d) => setState(() {
      _at += d.delta;
      _last = d.globalPosition;
    }),
    onPanEnd: (_) {
      setState(() {
        _drag = false;
        _at = Offset.zero;
      });
      widget.onDrop(_last);
    },
    onPanCancel: () => setState(() {
      _drag = false;
      _at = Offset.zero;
    }),
    child: AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final t = _shake.value;
        final dx = _shake.isAnimating
            ? (t < 0.3
                  ? -6 * t / 0.3
                  : t < 0.7
                  ? -6 + 12 * (t - 0.3) / 0.4
                  : 6 * (1 - (t - 0.7) / 0.3))
            : 0.0;
        return Transform.translate(
          offset: _at + Offset(dx, 0),
          child: Transform.scale(scale: _drag ? 1.06 : 1, child: child),
        );
      },
      child: widget.child,
    ),
  );
}

/// A dashed rounded outline.
class _Dashed extends Decoration {
  const _Dashed(this.color, this.radius, {this.openTop = false});
  final Color color;
  final double radius;

  /// No top edge: an open box, waiting to be filled.
  final bool openTop;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _DashedPainter(color, radius, openTop);
}

class _DashedPainter extends BoxPainter {
  _DashedPainter(this.color, this.radius, this.openTop);
  final Color color;
  final double radius;
  final bool openTop;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration cfg) {
    final r = RRect.fromRectAndRadius(
      (offset & cfg.size!).deflate(1.5),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = color;
    final b = r.outerRect;
    final path = openTop
        ? (Path()
            ..moveTo(b.left, b.top)
            ..lineTo(b.left, b.bottom - radius)
            ..quadraticBezierTo(b.left, b.bottom, b.left + radius, b.bottom)
            ..lineTo(b.right - radius, b.bottom)
            ..quadraticBezierTo(b.right, b.bottom, b.right, b.bottom - radius)
            ..lineTo(b.right, b.top))
        : (Path()..addRRect(r));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 14) {
        canvas.drawPath(m.extractPath(d, d + 8), paint);
      }
    }
  }
}

/// Paints a dashed rounded outline over any box (bars, gaps).
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.color,
    required this.radius,
    required this.child,
    this.openTop = false,
  });
  final Color color;
  final double radius;
  final bool openTop;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: _Dashed(color, radius, openTop: openTop),
    child: child,
  );
}
