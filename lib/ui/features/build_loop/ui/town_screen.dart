import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../data/repositories/town_repository.dart';
import '../../../core/parts/speak_button.dart';
import '../data/town_content.dart';
import '../flow/town_flow.dart';
import '../flow/town_ui.dart';
import '../game/town_game.dart';
import '../game/town_sprites.dart';
import 'lesson_panel.dart';
import 'town_kit.dart';
import 'town_overlays.dart';

// The town screen: Sunny Meadow, start to sunset. One Flame canvas (the
// isometric town, or the building site) with the town's chrome laid over
// it in Flutter — HUD, the fox's helper card, sheets, the lesson panel —
// all driven by the flow, as in the v5 demo.
class TownScreen extends StatefulWidget {
  const TownScreen({
    super.key,
    required this.onHome,
    this.repository,
    this.childId,
    this.band,
    this.childAge,
    this.startInTown = false,
    this.dayLength = const Duration(minutes: 30),
    this.dayFor,
    this.tryCheck,
    this.now,
  });

  /// Back to the app's Home (the tab bar's Home, and from Goodnight).
  final VoidCallback onHome;

  /// Where the town is kept (the phone and the server); null keeps
  /// nothing.
  final TownRepository? repository;
  final String? childId;

  /// The child's band, A–D. Null: from [childAge], else B.
  final String? band;
  final Future<int?> Function()? childAge;

  /// For trying things out: a new town opens with the mayor's house built.
  final bool startInTown;

  /// How long a town day lasts before sunset; [dayFor], when given and
  /// answering, says instead (the grown-up's setting for this child).
  final Duration dayLength;
  final Future<Duration> Function()? dayFor;

  /// For trying a site check out: carts, pegs or planks.
  final String? tryCheck;
  final DateTime Function()? now;

  @override
  State<TownScreen> createState() => TownScreenState();
}

class TownScreenState extends State<TownScreen> with WidgetsBindingObserver {
  TownGame? _game;
  TownFlow? _flow;
  final ui = TownUi();
  final _helperKey = GlobalKey();
  double _lastScale = 1;

  TownFlow? get flow => _flow;
  TownGame? get game => _game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  Future<void> _open() async {
    final sprites = await TownSprites.open();
    final content = await TownContent.load();
    final repo = widget.repository;
    final kept = repo == null ? null : await repo.load(widget.childId);
    var band = widget.band;
    if (band == null && widget.childAge != null) {
      try {
        band = content.bandForAge(
          await widget.childAge!().timeout(const Duration(seconds: 3)),
        );
      } on Object {
        // not known just now: the middle band
      }
    }
    var day = widget.dayLength;
    if (widget.dayFor != null) {
      try {
        day = await widget.dayFor!().timeout(const Duration(seconds: 5));
      } on Object {
        // not known just now: the usual day
      }
    }
    if (!mounted) return;
    final game = TownGame(sprites);
    final flow = TownFlow(
      game: game,
      ui: ui,
      content: content,
      band: band ?? 'B',
      dayLength: day,
      tryCheck: widget.tryCheck,
      startInTown: widget.startInTown,
      onLeaveTown: widget.onHome,
      saved: kept?.state,
      onSave: repo == null ? null : (s) => repo.save(widget.childId, s),
      valley: repo == null ? null : () => repo.valley(widget.childId),
      now: widget.now,
    );
    game.onTick = flow.tick;
    unawaited(game.kitReady.then((_) => flow.kitReady()));
    setState(() {
      _game = game;
      _flow = flow;
    });
    // once the game knows its size
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) flow.start();
    });
  }

  /// Leaving the app: keep the town now, and send it.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _flow?.save();
      unawaited(widget.repository?.flush());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flow?.dispose();
    unawaited(widget.repository?.flush());
    ui.dispose();
    super.dispose();
  }

  /// The lesson panel has a new height (told at every step of a resize).
  void _panelSized(Size size) {
    final flow = _flow;
    if (flow == null || !mounted) return;
    if ((size.height - ui.panelHeight).abs() <= 0.5) return;
    ui.panelHeight = size.height;
    if (ui.building && !ui.buildLite) flow.layoutSite();
    if (ui.buildLite) flow.panelChanged();
    ui.change();
  }

  void _afterLayout(double safeTop, double safeBottom) {
    final flow = _flow;
    if (flow == null) return;
    flow
      ..safeTop = safeTop
      ..safeBottom = safeBottom;
    final hb = _helperKey.currentContext?.findRenderObject() as RenderBox?;
    flow.town.helperTop =
        ui.helper != null && !ui.panelOn && hb != null && hb.hasSize
        ? hb.localToGlobal(Offset.zero).dy
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final game = _game, flow = _flow;
    final voice = ReadAloud.maybeOf(context);
    ui.speaker = voice?.say;
    if (game == null || flow == null) {
      return const ColoredBox(color: Color(0xFFBFE3FF));
    }
    final pad = MediaQuery.paddingOf(context);
    final sat = pad.top, sab = pad.bottom;
    return ListenableBuilder(
      listenable: ui,
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => mounted ? _afterLayout(sat, sab) : null,
        );
        return LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final small = size.height < 700;
            // through a build the panel's height counts even while it is
            // away between two questions, so the bar plate keeps its size
            // instead of growing and shrinking each time
            final panelH = ui.panelOn || ui.building ? ui.panelHeight : 0.0;
            final plateTop = sat + 74;
            final avail = size.height - panelH - 10 - plateTop;
            final view = ui.plate;
            var compact = true;
            var fit = 1.0;
            if (view != null) {
              final full = BarPlate.naturalHeight(view, false);
              compact = !ui.helped || avail / full < (small ? 0.75 : 0.92);
              fit = (avail / BarPlate.naturalHeight(view, compact)).clamp(
                0.55,
                1.0,
              );
            }
            final bfit = (avail / 254).clamp(0.55, 0.78);
            final wash = ui.wash;
            final stage = ui.buildLite ? ui.stage : null;
            return Listener(
              onPointerMove: (e) => flow.placePointerMove(e.localPosition),
              onPointerUp: (_) => flow.placePointerUp(),
              onPointerCancel: (_) => flow.placePointerUp(),
              child: Material(
                type: MaterialType.transparency,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // the world
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: ui.sunset ? 1 : 0),
                      duration: const Duration(milliseconds: 1200),
                      builder: (context, t, child) => ColorFiltered(
                        colorFilter: _sunsetAt(t),
                        child: child,
                      ),
                      child: Listener(
                        onPointerDown: (e) =>
                            flow.placePointerDown(e.localPosition),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onScaleStart: (_) {
                            _lastScale = 1;
                            game.town.panStart();
                          },
                          onScaleUpdate: (d) {
                            if (!game.town.visible || ui.building) return;
                            final k = d.scale / _lastScale;
                            _lastScale = d.scale;
                            game.town.panUpdate(
                              d.focalPointDelta,
                              k,
                              d.localFocalPoint,
                            );
                          },
                          onScaleEnd: (d) {
                            if (!game.town.visible || ui.building) return;
                            game.town.panEnd(d.velocity.pixelsPerSecond);
                          },
                          onTapUp: (d) {
                            if (game.town.visible) flow.tapMap(d.localPosition);
                          },
                          child: GameWidget(game: game),
                        ),
                      ),
                    ),
                    // the wash that leaves only the build in focus
                    if (wash != null)
                      IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: ui.washOn ? 1 : 0,
                          duration: const Duration(milliseconds: 450),
                          child: BuildWash(
                            center: wash.center,
                            radius: wash.radius,
                          ),
                        ),
                      ),
                    // a site check's scene
                    if (ui.siteCheck != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: sat + 72,
                        bottom: small ? 270 : 300,
                        child: AnimatedOpacity(
                          opacity: ui.siteCheckOn ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.bottomCenter,
                                child: SizedBox(
                                  width: size.width - 32,
                                  child: Builder(builder: ui.siteCheck!),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // HUD
                    Positioned(
                      left: 16,
                      right: 16,
                      top: sat + 10,
                      child: IgnorePointer(
                        ignoring: ui.hudHidden,
                        child: AnimatedOpacity(
                          opacity: ui.hudHidden ? 0 : 1,
                          duration: const Duration(milliseconds: 300),
                          child: TownHud(
                            ui: ui,
                            onHome: () => game.town.goHome(),
                            onLeave: flow.leave,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: sab + 28,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: ui.dragTip ? 1 : 0,
                          duration: const Duration(milliseconds: 350),
                          child: const Center(child: DragTip()),
                        ),
                      ),
                    ),
                    // zoom
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutBack,
                      right: 12,
                      bottom: sab + (ui.zoomUp ? 112 : 24),
                      child: IgnorePointer(
                        ignoring: !ui.zoomCtl,
                        child: AnimatedOpacity(
                          opacity: ui.zoomCtl ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: ZoomCtl(
                            ui: ui,
                            onIn: () => game.town.zoomBy(1.4),
                            onOut: () => game.town.zoomBy(1 / 1.4),
                          ),
                        ),
                      ),
                    ),
                    // tab bar
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: sab + 10,
                      child: AnimatedSlide(
                        offset: Offset(0, ui.tabBar ? 0 : 1.6),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        child: TownTabBar(flow: flow),
                      ),
                    ),
                    // bar plate and number bond
                    if (view != null && stage != null && stage.wide)
                      // a build with room: the plate lies under the
                      // picture, across the screen, with its key
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        left: 12,
                        right: 12,
                        top: stage.plateTop,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: ui.plateOn && !ui.bondOn ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              child: BarPlate(
                                key: ValueKey(BarPlate.stateOf(view)),
                                view: view,
                                compact: false,
                                wide: true,
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (view != null)
                      Positioned(
                        left: 12,
                        top: plateTop,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: ui.plateOn && !ui.bondOn ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: AnimatedScale(
                              scale: fit,
                              alignment: Alignment.topLeft,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              // a new picture, or an answer going in,
                              // cross-fades; the plate resizes with it
                              child: AnimatedSize(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topLeft,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 240),
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.topLeft,
                                    children: [...previous, ?current],
                                  ),
                                  child: BarPlate(
                                    key: ValueKey(
                                      '${BarPlate.stateOf(view)}|$compact',
                                    ),
                                    view: view,
                                    compact: compact,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 12,
                      top: plateTop,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: ui.bondOn ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          child: AnimatedScale(
                            scale: bfit,
                            alignment: Alignment.topLeft,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            child: BondBoard(
                              parts: ui.bondParts,
                              whole: ui.bondWhole,
                              mode: ui.bondMode,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // which piece this question builds, by the picture
                    if (stage != null)
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        left: stage.centre.dx - 110,
                        width: 220,
                        top: stage.centre.dy + stage.radius - 24,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity:
                                ui.pieceLabel.isNotEmpty &&
                                    ui.topOn &&
                                    !ui.siteCheckOn
                                ? 1
                                : 0,
                            duration: const Duration(milliseconds: 250),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 240),
                                child: PieceTag(
                                  key: ValueKey(ui.pieceLabel),
                                  label: ui.pieceLabel,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // top bar
                    Positioned(
                      left: 16,
                      right: 16,
                      top: sat + 10,
                      child: IgnorePointer(
                        ignoring: !ui.topOn,
                        child: AnimatedSlide(
                          offset: Offset(0, ui.topOn ? 0 : -0.23),
                          duration: const Duration(milliseconds: 300),
                          child: AnimatedOpacity(
                            opacity: ui.topOn ? 1 : 0,
                            duration: const Duration(milliseconds: 300),
                            child: LessonTopBar(ui: ui),
                          ),
                        ),
                      ),
                    ),
                    // lesson panel
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        ignoring: !ui.panelOn,
                        child: AnimatedSlide(
                          offset: Offset(0, ui.panelOn ? 0 : 1.05),
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: size.height * (small ? 0.7 : 0.64),
                            ),
                            child: SizeReporter(
                              onChange: _panelSized,
                              child: LessonPanel(ui: ui, safeBottom: sab),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // the fox
                    HelperHost(
                      ui: ui,
                      cardKey: _helperKey,
                      safeTop: sat,
                      safeBottom: sab,
                      small: small,
                    ),
                    // placing a building
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: sab + 12,
                      child: IgnorePointer(
                        ignoring: !ui.placeBar,
                        child: AnimatedSlide(
                          offset: Offset(0, ui.placeBar ? 0 : 1.6),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          child: PlaceBar(ui: ui),
                        ),
                      ),
                    ),
                    // passing effects
                    ConfettiLayer(seq: ui.confetti),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: size.height * 0.22 - 44,
                      child: IgnorePointer(
                        child: Center(
                          // pops in; fades away rather than vanishing
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            child: ui.finished
                                ? const FinishedBanner()
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                    if (ui.seedFloat != null)
                      IgnorePointer(
                        child: SeedFloat(
                          key: ValueKey(ui.seedFloatSeq),
                          seeds: ui.seedFloat!,
                          size: size,
                        ),
                      ),
                    IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: ui.wipe ? 1 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: const ColoredBox(color: Color(0xFFEAF4FF)),
                      ),
                    ),
                    if (ui.goodnight)
                      Goodnight(
                        safeTop: sat,
                        safeBottom: sab,
                        hidden: ui.grown,
                        onHold: flow.report,
                        onHome: widget.onHome,
                      ),
                    // the bottom sheet, over everything
                    SheetHost(ui: ui, safeBottom: sab, maxHeight: size.height),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// the demo's sunset (sepia 35 %, a little dimmer), [t] of the way there
ColorFilter _sunsetAt(double t) {
  final k = 0.35 * t, b = 1 - 0.08 * t;
  const sepia = [
    [0.393, 0.769, 0.189],
    [0.349, 0.686, 0.168],
    [0.272, 0.534, 0.131],
  ];
  final m = <double>[];
  for (var r = 0; r < 3; r++) {
    for (var c = 0; c < 3; c++) {
      m.add(((r == c ? 1 - k : 0.0) + sepia[r][c] * k) * b);
    }
    m
      ..add(0)
      ..add(0);
  }
  return ColorFilter.matrix([...m, 0.0, 0.0, 0.0, 1.0, 0.0]);
}

/// Round a build: everything else gives way to a calm sky over a pale
/// meadow, with clouds drifting by, and the build shows through a circle.
class BuildWash extends StatefulWidget {
  const BuildWash({super.key, required this.center, required this.radius});
  final Offset center;
  final double radius;

  @override
  State<BuildWash> createState() => _BuildWashState();
}

class _BuildWashState extends State<BuildWash>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 90),
  )..repeat();

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _drift,
    builder: (context, _) => CustomPaint(
      size: Size.infinite,
      painter: WashPainter(widget.center, widget.radius, _drift.value),
    ),
  );
}

class WashPainter extends CustomPainter {
  WashPainter(this.center, this.radius, this.drift);
  final Offset center;
  final double radius;

  /// 0..1, round and round: where the clouds are.
  final double drift;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final r = math.max(1.0, radius);
    canvas.saveLayer(all, Paint());
    // sky above, meadow below
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF7D6EEFF), Color(0xF7EAF6FF), Color(0xF7EEF7E2)],
          stops: [0, 0.45, 1],
        ).createShader(all),
    );
    // clouds, each at its own height and pace
    final cloud = Paint()..color = const Color(0xD9FFFFFF);
    for (final (y, k, pace, phase) in const [
      (0.16, 1.0, 1.0, 0.05),
      (0.30, 0.7, 1.6, 0.55),
      (0.44, 0.85, 1.25, 0.8),
    ]) {
      final span = size.width + 220;
      final x = ((drift * pace + phase) % 1) * span - 110;
      final cy = size.height * y;
      for (final (dx, dy, rad) in const [
        (-30.0, 4.0, 17.0),
        (-10.0, -8.0, 23.0),
        (14.0, -4.0, 20.0),
        (34.0, 5.0, 14.0),
        (2.0, 8.0, 19.0),
      ]) {
        canvas.drawCircle(Offset(x + dx * k, cy + dy * k), rad * k, cloud);
      }
    }
    // the build shows through, its edge soft
    canvas.drawRect(
      all,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = const RadialGradient(
          colors: [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
          stops: [0, 0.78, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(WashPainter old) =>
      old.center != center || old.radius != radius || old.drift != drift;
}
