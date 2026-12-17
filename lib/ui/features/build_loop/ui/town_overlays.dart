import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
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
  const TownHud({
    super.key,
    required this.ui,
    required this.onHome,
    required this.onLeave,
    this.visiting = false,
    this.isHome = false,
  });
  final TownUi ui;
  final VoidCallback onHome, onLeave;

  /// A grown-up looking in: the keys only. The seeds and the growth bar
  /// are the child's own game, and read too much like a score here.
  final bool visiting;

  /// The town is the app's home: there is no Home to go back to, so the
  /// key on the left is not Back but the grown-ups' lock (the way to the
  /// Family area, behind the passcode), there whenever the town is.
  final bool isHome;

  @override
  // tall enough to hold the keys under the plates: a key outside its
  // parent's box is drawn but cannot be tapped
  Widget build(BuildContext context) => SizedBox(
    height: 140,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        if (!visiting)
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
        Positioned(
          top: visiting ? 0 : 56,
          left: 0,
          child: _Eased(
            on: isHome ? ui.leaveBtn || ui.tabBar : ui.leaveBtn,
            child: Pressable(
              onTap: onLeave,
              travel: 3,
              semanticLabel: isHome ? 'For grown-ups' : 'Back',
              builder: (context, down) => Container(
                key: ValueKey(isHome ? 'town-family' : 'town-leave'),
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
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  isHome ? Icons.lock_rounded : Icons.arrow_back_rounded,
                  color: Tk.ink,
                  size: isHome ? 24 : 26,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: visiting ? 0 : 64,
          right: 0,
          child: _Eased(
            on: ui.homeBtn,
            child: Pressable(
              onTap: onHome,
              semanticLabel: visiting
                  ? 'Back to the mayor’s house'
                  : 'Back to my house',
              builder: (context, down) => Container(
                key: const ValueKey('town-home'),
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
        ),
      ],
    ),
  );
}

/// A key that eases in and out (a little scale and a fade), and takes no
/// taps while it is away.
class _Eased extends StatelessWidget {
  const _Eased({required this.on, required this.child});
  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !on,
    child: AnimatedOpacity(
      opacity: on ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: AnimatedScale(
        scale: on ? 1 : 0.8,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        child: child,
      ),
    ),
  );
}

// ── a grown-up looking in ──

/// For a grown-up looking at a child's town: whose it is, and what stands
/// in it, by name. Names only: no counts and no scores (PAR-03).
class VisitCard extends StatelessWidget {
  const VisitCard({
    super.key,
    required this.name,
    required this.made,
    required this.reached,
  });

  final String name;
  final ({List<String> built, List<String> building}) made;

  /// False: the server did not answer, so this is the phone's own copy.
  final bool reached;

  Widget _line(String label, List<String> names) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label  ',
            style: Tk.text(14, weight: FontWeight.w900, color: Tk.muted),
          ),
          TextSpan(text: names.join(', ')),
        ],
      ),
      style: Tk.text(16, height: 1.25),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final empty = made.built.isEmpty && made.building.isEmpty;
    return Semantics(
      container: true,
      child: Container(
        key: const ValueKey('town-visit-card'),
        padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x2423263A), offset: Offset(0, 5)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$name’s town',
                    style: Tk.text(20, weight: FontWeight.w900),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Look only',
                    style: Tk.text(13, weight: FontWeight.w900, color: Tk.navy),
                  ),
                ),
              ],
            ),
            if (empty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  reached
                      ? 'Nothing built yet. The town fills in as $name builds.'
                      : 'The town can’t be reached just now. Check the '
                            'internet and open it again.',
                  style: Tk.text(16, color: Tk.muted, height: 1.25),
                ),
              ),
            if (made.built.isNotEmpty) _line('Built', made.built),
            if (made.building.isNotEmpty)
              _line('Still building', made.building),
            if (!empty && !reached)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'No internet: this is the town as this phone last had it.',
                  style: Tk.text(13, color: Tk.muted, height: 1.25),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What a tap landed on, for a moment, for someone looking in.
class VisitCaption extends StatelessWidget {
  const VisitCaption({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: Tk.ink,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Tk.text(15, weight: FontWeight.w900, color: Colors.white),
      ),
    ),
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
  const TownTabBar({super.key, required this.flow, this.home = true});
  final TownFlow flow;

  /// Whether there is a Home to go to. Not when the town is the app's
  /// home: the tab is left out (the lock on the map is the grown-ups' way
  /// out), and comes back by itself when the town is a place to visit.
  final bool home;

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
            // one line, a little smaller where there is no room: on a
            // narrow phone "Neighbours" broke in the middle of the word
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Tk.text(13, height: 1.1),
                ),
              ),
            ),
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
          if (home) ...[
            const SizedBox(width: 8),
            _tab('🏠', 'Home', flow.tabHome),
          ],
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
  bool _top = false;

  @override
  Widget build(BuildContext context) {
    final ui = widget.ui;
    final h = ui.helper;
    if (h != null) {
      _shown = h;
      // where it stands is settled when it comes, and held while it
      // leaves: a card on its way out never jumps to the other end
      _top = ui.panelOn;
    }
    final on = h != null;
    final top = _top;
    final s = _shown;
    final card = s == null
        ? const SizedBox.shrink()
        : _HelperCard(
            key: widget.cardKey,
            state: s,
            onSpeak: () => ui.say(s.text, asked: true),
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
          child: AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: Column(
                key: ObjectKey(state),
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
                // each sheet slides in for itself, even straight after another
                key: ObjectKey(s),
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
  const _Slide({super.key, required this.open, required this.child});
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

/// The celebration when a build is finished: two bursts of confetti from
/// either side that arc up and tumble down, with a light shower from the
/// top, for as long as "Finished!" shows; it thins and fades out at the
/// end rather than stopping. A new [seq] plays it again; none has played
/// at 0. With calm motion nothing is drawn (the banner does the job).
class ConfettiLayer extends StatefulWidget {
  const ConfettiLayer({super.key, required this.seq});
  final int seq;

  /// How long one celebration runs.
  static const length = Duration(milliseconds: 3200);

  @override
  State<ConfettiLayer> createState() => _ConfettiLayerState();
}

class _Bit {
  _Bit({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.round,
    required this.spin,
    required this.flip,
    required this.sway,
    required this.born,
  });
  double x, y, vx, vy;
  final double size, spin, flip, sway, born;
  final Color color;
  final bool round;
  double angle = 0;
}

class _ConfettiLayerState extends State<ConfettiLayer>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: ConfettiLayer.length,
  )..addListener(_step);
  final _bits = <_Bit>[];
  double _t = 0; // seconds into the run
  Size _size = Size.zero;

  static const _colors = [
    Color(0xFFFFC531),
    Color(0xFF2F6BFF),
    Color(0xFFEE7A5E),
    Color(0xFF8FD16E),
    Color(0xFFA77BD0),
    Color(0xFF6CC8F0),
    Color(0xFFFFFFFF),
  ];

  @override
  void didUpdateWidget(ConfettiLayer old) {
    super.didUpdateWidget(old);
    if (old.seq != widget.seq) _play();
  }

  void _play() {
    _bits.clear();
    _t = 0;
    if (calmMotion(context) || _size.isEmpty) return;
    final r = math.Random();
    final w = _size.width, h = _size.height;
    double rnd(double a, double b) => a + r.nextDouble() * (b - a);
    _Bit bit(double x, double y, double vx, double vy, double born) => _Bit(
      x: x,
      y: y,
      vx: vx,
      vy: vy,
      size: rnd(7, 13),
      color: _colors[r.nextInt(_colors.length)],
      round: r.nextDouble() < 0.25,
      spin: rnd(-9, 9),
      flip: rnd(5, 11),
      sway: rnd(0, math.pi * 2),
      born: born,
    );
    // a burst from each side, up and inwards
    for (final left in [true, false]) {
      for (var i = 0; i < 55; i++) {
        final a = rnd(0.45, 1.3); // radians above the horizontal
        final v = rnd(0.7, 1.35) * h;
        _bits.add(
          bit(
            left ? -8 : w + 8,
            h * rnd(0.4, 0.52),
            // some cross the screen, some stay near their own side
            math.cos(a) * v * (left ? 1 : -1) * rnd(0.3, 0.95),
            -math.sin(a) * v,
            rnd(0, 0.18),
          ),
        );
      }
    }
    // and a shower from the top, a little later
    for (var i = 0; i < 40; i++) {
      _bits.add(
        bit(
          rnd(0, w),
          rnd(-40, -10),
          rnd(-20, 20),
          rnd(40, 140),
          rnd(0.2, 1.3),
        ),
      );
    }
    _last = 0;
    _c.forward(from: 0);
  }

  double _last = 0;

  void _step() {
    final now = _c.value * ConfettiLayer.length.inMilliseconds / 1000;
    final dt = (now - _last).clamp(0.0, 0.05);
    _last = now;
    _t = now;
    final gravity = _size.height * 1.15;
    final drag = math.exp(-1.7 * dt);
    for (final b in _bits) {
      if (now < b.born) continue;
      b
        ..vy += gravity * dt
        ..vx *= drag
        ..vy = math.min(b.vy * (b.vy < 0 ? drag : 1), _size.height * 0.55)
        ..x += (b.vx + math.sin(b.sway + now * 5) * 28) * dt
        ..y += b.vy * dt
        ..angle += b.spin * dt;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        _size = box.biggest;
        return AnimatedBuilder(
          animation: _c,
          builder: (context, _) => _c.isAnimating
              ? CustomPaint(
                  size: Size.infinite,
                  painter: _ConfettiPainter(_bits, _t, _c.value),
                )
              : const SizedBox.expand(),
        );
      },
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t, this.progress);
  final List<_Bit> bits;
  final double t, progress;

  @override
  void paint(Canvas canvas, Size size) {
    // the whole celebration fades over its last quarter
    final fade = progress < 0.75 ? 1.0 : (1 - (progress - 0.75) / 0.25);
    final paint = Paint();
    for (final b in bits) {
      if (t < b.born || b.y > size.height + 20) continue;
      paint.color = b.color.withValues(alpha: fade.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(b.x, b.y);
      canvas.rotate(b.angle);
      // a flat piece turning over: it narrows and widens as it tumbles
      canvas.scale(1, 0.25 + 0.75 * math.cos(b.sway + t * b.flip).abs());
      if (b.round) {
        canvas.drawCircle(Offset.zero, b.size * 0.45, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: b.size,
              height: b.size * 1.5,
            ),
            const Radius.circular(2.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => true;
}

// ── arriving ──

/// The way in, with the town as the app's home: the town's name and a
/// hello for the hour, over the map while the camera comes down, then
/// gone. Looked at, never tapped.
class Arrival extends StatefulWidget {
  const Arrival({super.key, required this.safeTop, required this.hour});
  final double safeTop;

  /// The hour of the day now (0..23), for the hello.
  final int hour;

  static String hello(int hour) => hour < 12
      ? 'Good morning, Mayor!'
      : hour < 17
      ? 'Good afternoon, Mayor!'
      : 'Good evening, Mayor!';

  @override
  State<Arrival> createState() => _ArrivalState();
}

class _ArrivalState extends State<Arrival> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();

  // in over the first part, held, out over the last
  late final Animation<double> _show = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 18,
    ),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 52),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeInCubic)),
      weight: 30,
    ),
  ]).animate(_c);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // a tight edge and a soft cloud of shade: white reads on bright grass
    const shade = [
      Shadow(color: Color(0xB3233F18), blurRadius: 3, offset: Offset(0, 2)),
      Shadow(color: Color(0x80233F18), blurRadius: 22, offset: Offset(0, 4)),
    ];
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => _c.isCompleted
            ? const SizedBox.shrink()
            : Opacity(
                opacity: _show.value,
                child: Transform.translate(
                  offset: Offset(0, (1 - _show.value) * 14),
                  child: child,
                ),
              ),
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, widget.safeTop + 118, 24, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Sunny Meadow',
                    key: const ValueKey('town-arrival'),
                    maxLines: 1,
                    style: Tk.text(
                      44,
                      weight: FontWeight.w900,
                      color: Colors.white,
                    ).copyWith(shadows: shade),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  Arrival.hello(widget.hour),
                  textAlign: TextAlign.center,
                  style: Tk.text(
                    20,
                    color: Colors.white,
                  ).copyWith(shadows: shade),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
    this.isHome = false,
  });
  final double safeTop, safeBottom;
  final bool hidden;
  final VoidCallback onHold, onHome;

  /// The town is the app's home: at night there is no Home to go to, only
  /// the grown-ups' way to the Family area.
  final bool isHome;

  @override
  State<Goodnight> createState() => _GoodnightState();
}

class _GoodnightState extends State<Goodnight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold;

  @override
  void initState() {
    super.initState();
    _hold =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..addStatusListener((s) {
            if (s == AnimationStatus.completed) {
              _hold.value = 0;
              widget.onHold();
            }
          });
  }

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
            // With the town as home one key is enough at night: the Family
            // area, behind the passcode. Two grown-up keys on one screen
            // only left families asking which was which.
            if (!widget.isHome)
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
                                child: const ColoredBox(
                                  color: Color(0x59FFFFFF),
                                ),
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
                      widget.isHome ? '🔒 Family area' : '🏠 Home',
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
