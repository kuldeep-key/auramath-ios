import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../flow/town_flow.dart';
import '../flow/town_ui.dart';
import 'town_kit.dart';

// The town's chrome over the map: the HUD, the fox's helper card, the tab
// bar, zoom keys, the sheet surface, and the passing effects (confetti,
// "Finished!", seeds floating up to the counter), each as the v5 demo
// styles it.

// ── HUD ──

class _Plate extends StatelessWidget {
  const _Plate({required this.child, this.label});
  final Widget child;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
      decoration: BoxDecoration(
        color: const Color(0xF5FFFFFF),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(color: Color(0x1F23263A), offset: Offset(0, 3)),
        ],
      ),
      child: child,
    ),
  );
}

class TownHud extends StatelessWidget {
  const TownHud({super.key, required this.ui, required this.onHome});
  final TownUi ui;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _Plate(
            label: 'Seeds',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🌱', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Text(
                  '${ui.seeds}',
                  style: Tk.text(20, weight: FontWeight.w900).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          _Plate(
            label: 'Town growth',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🏡', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Container(
                  width: 84,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6ECF7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.centerLeft,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    widthFactor: (ui.growth / 2).clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8FD16E), Color(0xFF5DBB63)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      if (ui.homeBtn)
        Positioned(
          top: 64,
          right: 0,
          child: Pressable(
            onTap: onHome,
            semanticLabel: 'Back to my house',
            builder: (context, down) => Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(color: Color(0x2423263A), offset: Offset(0, 5)),
                ],
              ),
              alignment: Alignment.center,
              child: const Text('🏠', style: TextStyle(fontSize: 34)),
            ),
          ),
        ),
    ],
  );
}

class DragTip extends StatelessWidget {
  const DragTip({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [
        BoxShadow(color: Color(0x2423263A), offset: Offset(0, 5)),
      ],
    ),
    child: Text(
      '👆 Drag to look around',
      style: Tk.text(18, weight: FontWeight.w900),
    ),
  );
}

class ZoomCtl extends StatelessWidget {
  const ZoomCtl({
    super.key,
    required this.ui,
    required this.onIn,
    required this.onOut,
  });
  final TownUi ui;
  final VoidCallback onIn, onOut;

  Widget _key(String s, String label, bool dim, VoidCallback onTap) => Opacity(
    opacity: dim ? 0.45 : 1,
    child: Pressable(
      onTap: onTap,
      travel: 3,
      semanticLabel: label,
      builder: (context, down) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xF5FFFFFF),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0x2423263A),
              offset: Offset(0, down ? 1 : 4),
            ),
            if (!down)
              const BoxShadow(
                color: Color(0x2923263A),
                offset: Offset(0, 10),
                blurRadius: 22,
              ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(s, style: Tk.text(30, weight: FontWeight.w900, height: 1)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _key('+', 'Zoom in', ui.zoomInDim, onIn),
      const SizedBox(height: 10),
      _key('−', 'Zoom out', ui.zoomOutDim, onOut),
    ],
  );
}

class TownTabBar extends StatelessWidget {
  const TownTabBar({super.key, required this.flow});
  final TownFlow flow;

  Widget _tab(
    String icon,
    String label,
    VoidCallback onTap, {
    bool main = false,
  }) => Expanded(
    child: Pressable(
      onTap: onTap,
      travel: 3,
      builder: (context, down) => Container(
        height: 72,
        margin: EdgeInsets.only(bottom: main ? 4 : 0),
        decoration: BoxDecoration(
          color: main ? Tk.yellow : null,
          borderRadius: BorderRadius.circular(20),
          boxShadow: main
              ? const [BoxShadow(color: Tk.yellowLip, offset: Offset(0, 4))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 26, height: 1.1)),
            const SizedBox(height: 2),
            Text(label, style: Tk.text(13, height: 1.1)),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Town menu',
    child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xF5FFFFFF),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x1F23263A), offset: Offset(0, 6)),
          BoxShadow(
            color: Color(0x2E23263A),
            offset: Offset(0, 14),
            blurRadius: 30,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tab('🔨', 'Build', flow.tabBuild, main: true),
          const SizedBox(width: 8),
          _tab('🏮', 'Town days', flow.tabDays),
          const SizedBox(width: 8),
          _tab('🏆', 'Neighbours', flow.tabBoard),
          const SizedBox(width: 8),
          _tab('🏠', 'Home', flow.tabHome),
        ],
      ),
    ),
  );
}

// ── the fox's helper card ──

class HelperHost extends StatefulWidget {
  const HelperHost({
    super.key,
    required this.ui,
    required this.cardKey,
    required this.safeTop,
    required this.safeBottom,
    required this.small,
  });
  final TownUi ui;
  final GlobalKey cardKey;
  final double safeTop, safeBottom;
  final bool small;

  @override
  State<HelperHost> createState() => _HelperHostState();
}

class _HelperHostState extends State<HelperHost> {
  HelperState? _shown; // kept while the card slides away

  @override
  Widget build(BuildContext context) {
    final ui = widget.ui;
    final h = ui.helper;
    if (h != null) _shown = h;
    final on = h != null;
    final top = ui.panelOn;
    final s = _shown;
    final card = s == null
        ? const SizedBox.shrink()
        : _HelperCard(
            key: widget.cardKey,
            state: s,
            onSpeak: () => ui.say(s.text),
            small: widget.small,
          );
    return Positioned(
      left: 16,
      right: 16,
      top: top ? widget.safeTop + 10 : null,
      bottom: top ? null : widget.safeBottom + 16,
      child: IgnorePointer(
        ignoring: !on,
        child: AnimatedSlide(
          offset: on ? Offset.zero : Offset(0, top ? -1.6 : 1.4),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
          child: card,
        ),
      ),
    );
  }
}

class _HelperCard extends StatelessWidget {
  const _HelperCard({
    super.key,
    required this.state,
    required this.onSpeak,
    required this.small,
  });
  final HelperState state;
  final VoidCallback onSpeak;
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: const [
        BoxShadow(color: Color(0x1423263A), offset: Offset(0, 8)),
        BoxShadow(
          color: Color(0x2E23263A),
          offset: Offset(0, 18),
          blurRadius: 40,
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: small ? 44 : 56,
          height: small ? 44 : 56,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE9C7),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '🦊',
            style: TextStyle(fontSize: small ? 26 : 34, height: 1.1),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  state.text,
                  style: Tk.text(small ? 17 : 20, height: 1.3),
                ),
              ),
              if (state.buttons.isNotEmpty) ...[
                const SizedBox(height: 14),
                for (var i = 0; i < state.buttons.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  TownBtn(
                    state.buttons[i].label,
                    key: ValueKey('helper-$i'),
                    kind:
                        state.buttons[i].kind ??
                        (i == state.buttons.length - 1
                            ? BtnKind.yellow
                            : BtnKind.white),
                    minHeight: small ? 56 : null,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onTap: () => state.onTap(i),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        SpeakKey(onTap: onSpeak),
      ],
    ),
  );
}

// ── placing a building ──

class PlaceBar extends StatelessWidget {
  const PlaceBar({super.key, required this.ui});
  final TownUi ui;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(ui.placeNudge),
    tween: Tween(begin: ui.placeNudge == 0 ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 350),
    builder: (context, t, child) => Transform.translate(
      offset: Offset(math.sin(t * math.pi * 2) * -6, 0),
      child: child,
    ),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3823263A),
            offset: Offset(0, 8),
            blurRadius: 30,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ui.placeTip,
            textAlign: TextAlign.center,
            style: Tk.text(18, weight: FontWeight.w900),
          ),
          if (ui.placeButtons) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TownBtn(
                    '↺ Put back',
                    kind: BtnKind.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    onTap: ui.onPlaceBack,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TownBtn(
                    '✓ Place here',
                    kind: ui.placeFits ? BtnKind.yellow : BtnKind.grey,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    onTap: ui.onPlaceHere,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

// ── the bottom sheet's surface ──

class SheetHost extends StatefulWidget {
  const SheetHost({
    super.key,
    required this.ui,
    required this.safeBottom,
    required this.maxHeight,
  });
  final TownUi ui;
  final double safeBottom, maxHeight;

  @override
  State<SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<SheetHost> {
  @override
  Widget build(BuildContext context) {
    final ui = widget.ui;
    final s = ui.sheet;
    final open = ui.sheetOpen && s != null;
    return IgnorePointer(
      ignoring: !open,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            opacity: open ? 1 : 0,
            duration: const Duration(milliseconds: 260),
            child: const ColoredBox(color: Color(0x4723263A)),
          ),
          if (s != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: _Slide(
                open: open,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: widget.maxHeight * (s.tall ? 0.9 : 0.86),
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      22,
                      16,
                      widget.safeBottom + 18,
                    ),
                    child: Builder(builder: s.builder),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Slides its child up from below on first show, and back down on close.
class _Slide extends StatefulWidget {
  const _Slide({required this.open, required this.child});
  final bool open;
  final Widget child;

  @override
  State<_Slide> createState() => _SlideState();
}

class _SlideState extends State<_Slide> {
  bool _in = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _in = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSlide(
    offset: Offset(0, widget.open && _in ? 0 : 1),
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    child: widget.child,
  );
}

// ── passing effects ──

class FinishedBanner extends StatelessWidget {
  const FinishedBanner({super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.6, end: 1),
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutBack,
    builder: (context, s, child) => Transform.scale(scale: s, child: child),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 18),
      decoration: BoxDecoration(
        color: Tk.yellow,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(color: Tk.yellowLip, offset: Offset(0, 8)),
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 20),
            blurRadius: 40,
          ),
        ],
      ),
      child: Text(
        'Finished!',
        style: Tk.text(40, weight: FontWeight.w900, height: 1.2),
      ),
    ),
  );
}

/// "+10 🌱": lifts a little, then flies up to the seed counter.
class SeedFloat extends StatelessWidget {
  const SeedFloat({super.key, required this.seeds, required this.size});
  final int seeds;
  final Size size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1400),
    curve: Curves.easeIn,
    builder: (context, t, child) {
      final a = (t / 0.6).clamp(0.0, 1.0);
      final b = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
      final dx = -size.width * 0.5 * b;
      final dy = -30 * a + (-size.height * 0.45 + 30) * b;
      return Stack(
        children: [
          Positioned(
            top: size.height * 0.45 + dy,
            left: dx,
            right: -dx,
            child: Center(
              child: Opacity(
                opacity: 1 - b,
                child: Transform.scale(scale: 1 - 0.6 * b, child: child),
              ),
            ),
          ),
        ],
      );
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(color: Color(0x2623263A), offset: Offset(0, 5)),
        ],
      ),
      child: Text(
        '+$seeds 🌱',
        style: Tk.text(34, weight: FontWeight.w900, height: 1.2),
      ),
    ),
  );
}

class ConfettiLayer extends StatefulWidget {
  const ConfettiLayer({super.key, required this.seq});
  final int seq;

  @override
  State<ConfettiLayer> createState() => _ConfettiLayerState();
}

class _ConfettiLayerState extends State<ConfettiLayer>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  );
  List<List<double>> _bits = const [];

  @override
  void didUpdateWidget(ConfettiLayer old) {
    super.didUpdateWidget(old);
    if (old.seq != widget.seq) {
      final r = math.Random();
      _bits = [
        for (var i = 0; i < 70; i++)
          [
            r.nextDouble(), // x
            r.nextDouble() * 0.4, // delay s
            1.6 + r.nextDouble() * 1.2, // fall s
            (r.nextDouble() - 0.5) * 120, // drift px
            r.nextDouble() * 720, // spin deg
            (i % 6).toDouble(),
          ],
      ];
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => _c.isAnimating
        ? CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(_bits, _c.value * 3.4),
          )
        : const SizedBox.expand(),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t);
  final List<List<double>> bits;
  final double t;

  static const _colors = [
    Color(0xFFFFC531),
    Color(0xFF2F6BFF),
    Color(0xFFEE7A5E),
    Color(0xFF8FD16E),
    Color(0xFFA77BD0),
    Color(0xFF6CC8F0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bits) {
      final p = ((t - b[1]) / b[2]).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      canvas.save();
      canvas.translate(
        b[0] * size.width + b[3] * p,
        -12 + size.height * 1.1 * p,
      );
      canvas.rotate(b[4] * p * math.pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, -7, 10, 14),
          const Radius.circular(3),
        ),
        Paint()..color = _colors[b[5].toInt()],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ── goodnight ──

class Goodnight extends StatefulWidget {
  const Goodnight({
    super.key,
    required this.safeTop,
    required this.safeBottom,
    required this.hidden,
    required this.onHold,
    required this.onHome,
  });
  final double safeTop, safeBottom;
  final bool hidden;
  final VoidCallback onHold, onHome;

  @override
  State<Goodnight> createState() => _GoodnightState();
}

class _GoodnightState extends State<Goodnight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            _hold.value = 0;
            widget.onHold();
          }
        });

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 600),
    builder: (context, t, child) => Opacity(opacity: t, child: child),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xEB2E346E), Color(0xE0FFA078)],
        ),
      ),
      child: Visibility(
        visible: !widget.hidden,
        maintainState: true,
        maintainAnimation: true,
        maintainSize: true,
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Goodnight, Mayor!',
                      textAlign: TextAlign.center,
                      style: Tk.text(
                        36,
                        weight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'See you tomorrow in Sunny Meadow.',
                      textAlign: TextAlign.center,
                      style: Tk.text(20, color: const Color(0xF2FFFFFF)),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: widget.safeTop + 12,
              right: 16,
              child: Semantics(
                button: true,
                label: 'For grown-ups: press and hold for 3 seconds',
                child: GestureDetector(
                  onTapDown: (_) => _hold.forward(from: 0),
                  onTapUp: (_) => _hold.value = 0,
                  onTapCancel: () => _hold.value = 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedBuilder(
                      animation: _hold,
                      builder: (context, child) => Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: Color(0x2EFFFFFF)),
                          ),
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: _hold.value,
                              child: const ColoredBox(color: Color(0x59FFFFFF)),
                            ),
                          ),
                          child!,
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        child: Text(
                          'Grown-ups: hold 3 s',
                          style: Tk.text(15, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: widget.safeBottom + 24,
              child: Center(
                child: GestureDetector(
                  onTap: widget.onHome,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x2EFFFFFF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '🏠 Home',
                      style: Tk.text(17, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── the town's home screen ──

class TownSplash extends StatefulWidget {
  const TownSplash({
    super.key,
    required this.name,
    required this.avatar,
    required this.safeTop,
    required this.safeBottom,
    required this.onGo,
    required this.onDays,
    required this.onBoard,
    required this.onLock,
    required this.onBack,
  });
  final String name, avatar;
  final double safeTop, safeBottom;
  final VoidCallback onGo, onDays, onBoard, onLock, onBack;

  @override
  State<TownSplash> createState() => _TownSplashState();
}

class _TownSplashState extends State<TownSplash>
    with SingleTickerProviderStateMixin {
  late final _rays = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 80),
  )..repeat();

  @override
  void dispose() {
    _rays.dispose();
    super.dispose();
  }

  Widget _navyKey({
    required Widget child,
    required VoidCallback onTap,
    double? width,
    double height = 72,
    double radius = 22,
    String? label,
  }) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (context, down) => Container(
      width: width,
      height: height,
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9EE),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [BoxShadow(color: Tk.navy, offset: Offset(0, down ? 1 : 5))],
      ),
      alignment: Alignment.center,
      child: child,
    ),
  );

  Widget _face(double size, double border, {bool round = true}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Tk.yellow,
      shape: round ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: round ? null : BorderRadius.circular(size / 2),
      border: Border.all(color: Tk.navy, width: border),
      image: DecorationImage(
        image: AssetImage(widget.avatar),
        fit: BoxFit.cover,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final hero = math.min(220.0, h * 0.34);
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.3),
              radius: 1.2,
              colors: [
                Color(0xFF4C86FF),
                Color(0xFF2F6BFF),
                Color(0xFF1C47C9),
                Color(0xFF13328F),
              ],
              stops: [0, 0.38, 0.75, 1],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _rays,
          builder: (context, _) =>
              CustomPaint(painter: _RaysPainter(_rays.value * 2 * math.pi)),
        ),
        for (final (x, y) in const [
          (0.22, 0.12),
          (0.80, 0.30),
          (0.10, 0.62),
          (0.86, 0.58),
        ])
          Align(
            alignment: Alignment(x * 2 - 1, y * 2 - 1),
            child: const CustomPaint(size: Size(12, 12), painter: _Spark()),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            widget.safeTop + 16,
            20,
            widget.safeBottom + 18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: widget.onBack,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _face(52, 3),
                        const SizedBox(width: 10),
                        Text(
                          widget.name,
                          style: Tk.text(
                            22,
                            weight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _navyKey(
                    width: 60,
                    height: 60,
                    radius: 18,
                    label: 'For grown-ups',
                    onTap: widget.onLock,
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Tk.navy,
                      size: 26,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _face(hero, 4),
                    const SizedBox(height: 16),
                    Container(
                      margin: const EdgeInsets.only(bottom: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Tk.yellow,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Tk.navy, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Tk.navy, offset: Offset(0, 5)),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Your town is waiting!',
                          style: Tk.text(
                            26,
                            weight: FontWeight.w900,
                            color: const Color(0xFF1B2350),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TownBtn(
                'Let’s go',
                key: const ValueKey('town-go'),
                onTap: widget.onGo,
                wide: true,
                minHeight: 76,
                fontSize: 26,
                leading: const Icon(
                  Icons.play_arrow_rounded,
                  color: Color(0xFF1B2350),
                  size: 30,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _navyKey(
                      onTap: widget.onDays,
                      child: Text(
                        '🏮 Town days',
                        style: Tk.text(
                          19,
                          weight: FontWeight.w900,
                          color: Tk.navy,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _navyKey(
                      onTap: widget.onBoard,
                      child: Text(
                        '🏆 Neighbours',
                        style: Tk.text(
                          19,
                          weight: FontWeight.w900,
                          color: Tk.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.angle);
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.longestSide * 1.2;
    final p = Paint()..color = const Color(0x0FFFFFFF);
    for (var d = 0.0; d < 360; d += 22) {
      final a = angle + d * math.pi / 180;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..arcTo(
            Rect.fromCircle(center: c, radius: r),
            a,
            9 * math.pi / 180,
            false,
          )
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.angle != angle;
}

class _Spark extends CustomPainter {
  const _Spark();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()..addPolygon([
        Offset(w * 0.5, 0),
        Offset(w * 0.62, h * 0.38),
        Offset(w, h * 0.5),
        Offset(w * 0.62, h * 0.62),
        Offset(w * 0.5, h),
        Offset(w * 0.38, h * 0.62),
        Offset(0, h * 0.5),
        Offset(w * 0.38, h * 0.38),
      ], true),
      Paint()..color = const Color(0xBFFFFFFF),
    );
  }

  @override
  bool shouldRepaint(_) => false;
}
