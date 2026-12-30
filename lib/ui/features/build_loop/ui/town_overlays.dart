import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../flow/town_flow.dart';
import '../flow/town_ui.dart';
import 'town_kit.dart';

// The town's chrome over the map: the top bar, the fox's speech card, the
// bottom bar, zoom keys, the sheet surface, and the passing effects
// (confetti, the win card, seeds floating up to the counter), each in the
// farm valley UI kit's look (Figma, handoff document 8).

// ── HUD ──

class _Plate extends StatelessWidget {
  const _Plate({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    margin: const EdgeInsets.only(bottom: 4),
    padding: const EdgeInsets.fromLTRB(6, 0, 14, 0),
    decoration: BoxDecoration(
      gradient: Fv.cardFace,
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [
        BoxShadow(color: Fv.creamLipStrong, offset: Offset(0, 4)),
      ],
    ),
    child: child,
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
    this.onCoins,
  });
  final TownUi ui;
  final VoidCallback onHome, onLeave;

  /// A tap on the coins plate: the fox says what coins are for.
  final VoidCallback? onCoins;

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
    height: 196,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        if (!visiting)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // the coins, as a number (D-2026-12-24-11: shown as a number,
              // earned for finishing, only spent); a tap says what they are
              // for
              Pressable(
                onTap: onCoins,
                travel: 2,
                semanticLabel:
                    '${ui.seeds} ${ui.seeds == 1 ? 'coin' : 'coins'}',
                builder: (context, down) => _Plate(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _Picture('🪙'),
                      const SizedBox(width: 8),
                      Text(
                        '${ui.seeds}',
                        key: const ValueKey('town-coins'),
                        style: Fv.label.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // a long name on a little phone ends in "…", never overflows
              Flexible(child: _TownPlate(ui.townName)),
            ],
          ),
        Positioned(
          top: visiting ? 0 : 60,
          left: 0,
          child: _Eased(
            on: isHome ? ui.leaveBtn || ui.tabBar : ui.leaveBtn,
            child: TownIconBtn(
              key: ValueKey(isHome ? 'town-family' : 'town-leave'),
              onTap: onLeave,
              label: isHome ? 'For grown-ups' : 'Back',
              child: Icon(
                // never a padlock on a child's screen (BAN-05)
                isHome
                    ? Icons.supervisor_account_rounded
                    : Icons.chevron_left_rounded,
                size: isHome ? 24 : 30,
              ),
            ),
          ),
        ),
        if (!visiting)
          Positioned(
            top: 120,
            left: 0,
            child: _Eased(
              on: ui.tabBar,
              child: _VoiceKey(ui: ui),
            ),
          ),
        Positioned(
          top: visiting ? 0 : 64,
          right: 0,
          child: _Eased(
            on: ui.homeBtn,
            child: TownIconBtn(
              key: const ValueKey('town-home'),
              onTap: onHome,
              size: 64,
              label: visiting
                  ? 'Back to the mayor’s house'
                  : 'Back to my house',
              child: const Text('🏠', style: TextStyle(fontSize: 32)),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The child's own voice switch (the demo's "I'll read to you!"): with
/// it off the fox is quiet, and a tap on the speaker still reads a line.
class _VoiceKey extends StatelessWidget {
  const _VoiceKey({required this.ui});
  final TownUi ui;

  @override
  Widget build(BuildContext context) => TownIconBtn(
    key: const ValueKey('town-voice'),
    label: ui.readAloud
        ? 'Voice on. Tap to turn it off'
        : 'Voice off. Tap to turn it on',
    onTap: () {
      ui.readAloud = !ui.readAloud;
      if (ui.readAloud) {
        ui.say('I’ll read to you!');
      } else {
        ui.hush();
      }
      ui.notifyListeners();
    },
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Icon(
        ui.readAloud ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        key: ValueKey(ui.readAloud),
        size: 26,
      ),
    ),
  );
}

/// A picture slot in a round well (the kit's dashed circles, until the
/// asset pack's pictures come).
class _Picture extends StatelessWidget {
  const _Picture(this.emoji, {this.size = 32});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: Fv.pictureWell,
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: Text(emoji, style: TextStyle(fontSize: size * 0.56, height: 1.1)),
  );
}

/// The town plate: the town's name on wood. No number and no progress
/// bar on it: the town itself shows how it has grown.
class _TownPlate extends StatelessWidget {
  const _TownPlate(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => Semantics(
    label: name,
    child: Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(14, 7, 14, 9),
      decoration: BoxDecoration(
        gradient: Fv.woodFace,
        borderRadius: BorderRadius.circular(Fv.rKey),
        boxShadow: const [BoxShadow(color: Fv.woodLip, offset: Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Fv.label.copyWith(height: 1.15),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The kit's progress bar: a cream track, a leaf fill that grows.
class FvProgress extends StatelessWidget {
  const FvProgress({super.key, required this.value, this.width = 96});
  final double value, width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 8,
    decoration: BoxDecoration(
      color: Fv.creamHi,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Fv.woodLip.withValues(alpha: 0.45)),
    ),
    alignment: Alignment.centerLeft,
    child: AnimatedFractionallySizedBox(
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      widthFactor: value.clamp(0.0, 1.0),
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Fv.leaf,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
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
          gradient: Fv.cardFace,
          borderRadius: BorderRadius.circular(Fv.rSheet),
          boxShadow: Fv.cardShadow,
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
                    style: Fv.heading.copyWith(fontSize: 20),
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
                    color: Fv.creamHi,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Fv.creamLipStrong),
                  ),
                  child: Text(
                    'Look only',
                    style: Fv.small.copyWith(color: Fv.ink2),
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
        color: Fv.night,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Fv.label.copyWith(color: Fv.cream),
      ),
    ),
  );
}

class DragTip extends StatelessWidget {
  const DragTip({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    decoration: BoxDecoration(
      gradient: Fv.cardFace,
      borderRadius: BorderRadius.circular(Fv.rControl),
      boxShadow: Fv.cardShadow,
    ),
    child: Text('Drag to look around', style: Fv.heading),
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

  Widget _key(IconData icon, String label, bool dim, VoidCallback onTap) =>
      TownIconBtn(
        onTap: dim ? null : onTap,
        label: label,
        child: Icon(icon, size: 26),
      );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _key(Icons.add_rounded, 'Zoom in', ui.zoomInDim, onIn),
      const SizedBox(height: 10),
      _key(Icons.remove_rounded, 'Zoom out', ui.zoomOutDim, onOut),
    ],
  );
}

class TownTabBar extends StatelessWidget {
  const TownTabBar({
    super.key,
    required this.flow,
    this.home = true,
    this.point = false,
  });
  final TownFlow flow;

  /// Nothing tapped for a while: a hand bobs over Build, with the line.
  final bool point;

  /// Whether there is a Home to go to. Not when the town is the app's
  /// home: the tab is left out (the lock on the map is the grown-ups' way
  /// out), and comes back by itself when the town is a place to visit.
  final bool home;

  Widget _tab(IconData icon, String label, VoidCallback onTap, {bool? hand}) =>
      Expanded(
        child: hand == null
            ? _key(icon, label, onTap)
            : Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                // the key keeps the tab's full width, like its neighbours
                // (a loose Stack shrank Build to its icon and label)
                fit: StackFit.passthrough,
                children: [
                  _key(icon, label, onTap),
                  Positioned(
                    bottom: 62,
                    child: IgnorePointer(child: _PointHand(on: hand)),
                  ),
                ],
              ),
      );

  Widget _key(IconData icon, String label, VoidCallback onTap) => Pressable(
    onTap: onTap,
    travel: 3,
    semanticLabel: label,
    builder: (context, down) => Container(
      height: 56,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        gradient: down ? null : Fv.cardFace,
        color: down ? Fv.butterSoft : null,
        borderRadius: BorderRadius.circular(Fv.rKey),
        boxShadow: [
          BoxShadow(color: Fv.creamLipStrong, offset: Offset(0, down ? 1 : 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: Fv.ink),
          const SizedBox(height: 2),
          // one line, a little smaller where there is no room: on a
          // narrow phone "Neighbors" broke in the middle of the word
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: Fv.small.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Town menu',
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: BoxDecoration(
        gradient: Fv.sheetFace,
        borderRadius: BorderRadius.circular(Fv.rSheet),
        boxShadow: Fv.sheetShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // no day count and no board of other towns on a child's screen
          // (V52-11, STK-02): the menu is only what the child can do
          _tab(Icons.menu_book_rounded, 'Goals', flow.tabGoals),
          const SizedBox(width: 8),
          _tab(Icons.handyman_rounded, 'Build', flow.tabBuild, hand: point),
          if (home) ...[
            const SizedBox(width: 8),
            _tab(Icons.home_rounded, 'Home', flow.tabHome),
          ],
        ],
      ),
    ),
  );
}

/// The idle hand over Build: "Tap Build to keep going!" and a finger
/// that bobs. Eases in and out; never takes a tap.
class _PointHand extends StatefulWidget {
  const _PointHand({required this.on});
  final bool on;

  @override
  State<_PointHand> createState() => _PointHandState();
}

class _PointHandState extends State<_PointHand>
    with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void _sync() {
    if (widget.on && !calmMotion(context)) {
      if (!_bob.isAnimating) _bob.repeat(reverse: true);
    } else {
      _bob.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_PointHand old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    key: const ValueKey('town-point-hand'),
    opacity: widget.on ? 1 : 0,
    duration: const Duration(milliseconds: 300),
    child: AnimatedBuilder(
      animation: _bob,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * Curves.easeInOut.transform(_bob.value)),
        child: child,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              gradient: Fv.cardFace,
              borderRadius: BorderRadius.circular(999),
              boxShadow: Fv.cardShadow,
            ),
            child: Text(
              'Tap Build to keep going!',
              softWrap: false,
              style: Fv.small.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const Text('👇', style: TextStyle(fontSize: 30, height: 1.1)),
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
            // a card with no buttons can always be closed (the kit's X)
            onClose: s.buttons.isEmpty
                ? () {
                    ui.hush();
                    ui.hideHelper();
                  }
                : null,
            small: widget.small,
          );
    return Positioned(
      left: 16,
      right: 16,
      top: top ? widget.safeTop + 10 : null,
      bottom: top ? null : widget.safeBottom + 16,
      child: IgnorePointer(
        ignoring: !on,
        // a card slid away is not read out by VoiceOver either
        child: ExcludeSemantics(
          excluding: !on,
          child: AnimatedSlide(
            offset: on ? Offset.zero : Offset(0, top ? -1.6 : 1.4),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            child: card,
          ),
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
    this.onClose,
  });
  final HelperState state;
  final VoidCallback onSpeak;
  final VoidCallback? onClose;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final b = state.buttons;
    Widget btn(int i) => TownBtn(
      b[i].label,
      key: ValueKey('helper-$i'),
      kind: b[i].kind ?? (i == b.length - 1 ? BtnKind.yellow : BtnKind.white),
      minHeight: small ? 48 : 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      onTap: () => state.onTap(i),
    );
    // The kit's speech card: who speaks and the speaker key on top, the
    // words below at full width, so they never run around a button; two
    // buttons side by side, the main one on the right.
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
      decoration: BoxDecoration(
        gradient: Fv.cardFace,
        borderRadius: BorderRadius.circular(Fv.rSheet),
        boxShadow: Fv.cardShadow,
      ),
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
              Row(
                children: [
                  BrambleFace(size: small ? 36 : 44),
                  const SizedBox(width: 10),
                  // who is speaking, as the kit's speech card names him
                  Expanded(
                    child: Text(
                      'Grandpa Bramble',
                      key: const ValueKey('helper-name'),
                      style: Fv.small.copyWith(color: Fv.leaf),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SpeakKey(onTap: onSpeak, size: 48),
                  if (onClose case final close?) ...[
                    const SizedBox(width: 8),
                    CloseKey(key: const ValueKey('helper-close'), onTap: close),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  state.text,
                  style: small ? Fv.questionSmall : Fv.speech,
                ),
              ),
              if (b.isNotEmpty) ...[
                const SizedBox(height: 14),
                if (b.length == 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: btn(0)),
                      const SizedBox(width: 12),
                      Expanded(child: btn(1)),
                    ],
                  )
                else
                  for (var i = 0; i < b.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    btn(i),
                  ],
              ],
            ],
          ),
        ),
      ),
    );
  }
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
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: Fv.sheetFace,
        borderRadius: BorderRadius.circular(Fv.rSheet),
        boxShadow: Fv.sheetShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const BrambleFace(),
              const SizedBox(width: 10),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  // every tip is laid out at the column's full width, so
                  // one never wraps a word a line ("Nice road! / Draw /
                  // more, or", seen on a phone, 29 Dec)
                  layoutBuilder: (cur, prev) => Stack(
                    alignment: Alignment.centerLeft,
                    fit: StackFit.passthrough,
                    children: [...prev, ?cur],
                  ),
                  child: Text(
                    ui.placeTip,
                    key: ValueKey(ui.placeTip),
                    style: Fv.heading,
                  ),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: ui.placeButtons
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TownBtn(
                              ui.placeBackLabel,
                              kind: BtnKind.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              onTap: ui.onPlaceBack,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            // "Place here" on a spot that does not fit still takes a
                            // tap: the bar nudges and the fox says why
                            child: TownBtn(
                              ui.placeHereLabel,
                              kind: ui.placeFits
                                  ? BtnKind.yellow
                                  : BtnKind.grey,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              onTap: ui.onPlaceHere,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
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
            child: const ColoredBox(color: Fv.scrim),
          ),
          if (s != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: _Slide(
                // each sheet slides in for itself, even straight after another
                key: ObjectKey(s),
                open: open,
                // the kit's bottom sheet: it floats 8 pt from both sides
                // and the bottom, all four corners round
                child: Container(
                  width: double.infinity,
                  margin: EdgeInsets.fromLTRB(
                    8,
                    0,
                    8,
                    widget.safeBottom > 0 ? widget.safeBottom : 8,
                  ),
                  constraints: BoxConstraints(
                    maxHeight: widget.maxHeight * (s.tall ? 0.9 : 0.86),
                  ),
                  decoration: BoxDecoration(
                    gradient: Fv.sheetFace,
                    borderRadius: BorderRadius.circular(Fv.rSheet),
                    boxShadow: Fv.sheetShadow,
                  ),
                  clipBehavior: Clip.antiAlias,
                  // a change inside (a round's next step, a new tab) grows
                  // or shrinks the sheet smoothly, never in one jump
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.bottomCenter,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                      child: Builder(builder: s.builder),
                    ),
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
    // the kit's win card: a moment, so it leaves by itself and has no
    // close button
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
      decoration: BoxDecoration(
        gradient: Fv.cardFace,
        borderRadius: BorderRadius.circular(Fv.rCard),
        boxShadow: const [
          BoxShadow(color: Fv.creamLip, offset: Offset(0, 6)),
          BoxShadow(
            color: Color(0x334A3420),
            offset: Offset(0, 18),
            blurRadius: 36,
          ),
        ],
      ),
      child: Text('Finished!', style: Fv.display),
    ),
  );
}

/// "+10 coins": lifts a little, then flies up to the coin counter.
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
    // the kit's reward tile: the coin and how many (D-2026-12-24-11)
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      decoration: BoxDecoration(
        gradient: Fv.cardFace,
        borderRadius: BorderRadius.circular(Fv.rControl),
        boxShadow: Fv.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Picture('🪙', size: 36),
          const SizedBox(height: 4),
          Text('+$seeds ${seeds == 1 ? 'coin' : 'coins'}', style: Fv.label),
        ],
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
    Fv.barFirst,
    Fv.leaf,
    Fv.barSecond,
    Fv.barWhole,
    Fv.wood,
    Fv.butterTop,
    Fv.creamHi,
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
  const Arrival({
    super.key,
    required this.safeTop,
    required this.hour,
    this.town = 'Sunny Meadow',
  });
  final double safeTop;
  final String town;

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
  Widget build(BuildContext context) => IgnorePointer(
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
      // the town's name on a card, as the kit's sky card has the wordmark
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, widget.safeTop + 118, 24, 0),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
            decoration: BoxDecoration(
              gradient: Fv.cardFace,
              borderRadius: BorderRadius.circular(Fv.rCard),
              boxShadow: Fv.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.town,
                    key: const ValueKey('town-arrival'),
                    maxLines: 1,
                    style: Fv.wordmark.copyWith(fontSize: 36, height: 1.2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Arrival.hello(widget.hour),
                  textAlign: TextAlign.center,
                  style: Fv.speech,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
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
    this.town = 'Sunny Meadow',
    this.resting = false,
  });
  final String town;

  /// The rest halfway through the day, not the night.
  final bool resting;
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
    // the kit's goodnight: the town under the night plate, and a speech
    // card at the foot
    child: ColoredBox(
      color: Fv.night.withValues(alpha: 0.9),
      // the grown-ups' hold fades the night card away, never a blink
      child: AnimatedOpacity(
        opacity: widget.hidden ? 0 : 1,
        duration: const Duration(milliseconds: 220),
        child: IgnorePointer(
          ignoring: widget.hidden,
          child: Stack(
            children: [
              Positioned(
                left: 16,
                right: 16,
                bottom: widget.safeBottom + 88,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  decoration: BoxDecoration(
                    gradient: Fv.cardFace,
                    borderRadius: BorderRadius.circular(Fv.rSheet),
                    boxShadow: Fv.cardShadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BrambleFace(size: 44, sleepy: true),
                      const SizedBox(height: 8),
                      Text(
                        widget.resting
                            ? 'Rest time, Mayor!'
                            : 'Goodnight, Mayor!',
                        style: Fv.title,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.resting
                            ? 'Come back later to finish your day in ${widget.town}.'
                            : '${widget.town} is going to sleep.',
                        style: Fv.speech,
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
                                child: ColoredBox(color: Color(0x2EFFFAF0)),
                              ),
                              Positioned.fill(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: _hold.value,
                                  child: const ColoredBox(
                                    color: Color(0x59FFFAF0),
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
                              style: Fv.label.copyWith(color: Fv.cream),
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
                  child: Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: widget.onHome,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFAF0),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.isHome
                                  ? Icons.supervisor_account_rounded
                                  : Icons.home_rounded,
                              size: 18,
                              color: Fv.cream,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              widget.isHome ? 'Family area' : 'Home',
                              style: Fv.label.copyWith(color: Fv.cream),
                            ),
                          ],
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
  );
}

/// A question over the whole town, with Bramble and two answers: back
/// from another app mid-build ("Welcome back!"), or Back pressed on the
/// town that is Home ("Leave Auramath?") (Hard, 30 Dec).
class TownQuestion extends StatelessWidget {
  const TownQuestion({
    super.key,
    required this.title,
    required this.line,
    required this.yes,
    required this.no,
    required this.onYes,
    required this.onNo,
  });
  final String title, line, yes, no;
  final VoidCallback onYes, onNo;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Fv.ink.withValues(alpha: 0.35),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FvCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: BrambleFace(size: 72)),
              const SizedBox(height: 10),
              Text(title, textAlign: TextAlign.center, style: Fv.title),
              const SizedBox(height: 4),
              Text(line, textAlign: TextAlign.center, style: Fv.speech),
              const SizedBox(height: 16),
              TownBtn(yes, wide: true, onTap: onYes),
              const SizedBox(height: 8),
              TownBtn(no, wide: true, kind: BtnKind.white, onTap: onNo),
            ],
          ),
        ),
      ),
    ),
  );
}
