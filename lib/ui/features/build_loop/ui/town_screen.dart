import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/town_repository.dart';
import '../../../core/parts/speak_button.dart';
import '../../lesson/views/break_views.dart' show LessonsPausedView;
import '../../setup/views/year_screen.dart' show yearIdFrom;
import '../data/town_spec.dart';
import '../data/town_content.dart';
import '../data/town_skill.dart';
import '../flow/town_flow.dart';
import '../flow/town_ui.dart';
import '../game/gfx.dart' show TownColors;
import '../game/town_game.dart';
import '../game/town_sprites.dart';
import 'lesson_panel.dart';
import 'town_kit.dart';
import 'town_overlays.dart';

/// What the grown-up's Settings say about how the town speaks and looks:
/// the child's Read aloud, and this phone's own two.
typedef TownHelps = ({bool readAloud, bool biggerKeys, bool barPatterns});

// The town screen: Sunny Meadow, start to sunset. One Flame canvas (the
// isometric town, or the building site) with the town's chrome laid over
// it in Flutter — HUD, the fox's helper card, sheets, the lesson panel —
// all driven by the flow, as in the v5 demo.
class TownScreen extends StatefulWidget {
  const TownScreen({
    super.key,
    required this.onHome,
    this.onPickLook,
    this.mayorFace,
    this.repository,
    this.childId,
    this.band,
    this.childGrade,
    this.startInTown = false,
    this.dayLength = const Duration(minutes: 30),
    this.dayFor,
    this.restHalfway = false,
    this.buyLand = false,
    this.firstDay = false,
    this.helpsFor,
    this.tryCheck,
    this.now,
    this.visitOf,
    this.isHome = false,
    this.spec = const TownSpec(),
  });

  /// Back to the app's Home (the tab bar's Home, and from Goodnight); for
  /// a grown-up looking in, back to where they came from. With [isHome],
  /// the grown-ups' way out instead: the Family area's lock.
  final VoidCallback onHome;

  /// The look picker, after the welcome (null: none).
  final Future<void> Function()? onPickLook;

  /// The mayor's look, drawn at a size (null: a plain face).
  final Widget Function(double size)? mayorFace;

  /// A grown-up looking at a child's town from the Family area: the
  /// child's name. The town is shown as it stands, to look round: no
  /// story, no builds, and nothing is saved. Null: the child's own town.
  final String? visitOf;

  /// The town is the app's home (flag `build_loop`): the child lands here
  /// and there is no other Home. No Home tab, no Back; a lock for the
  /// grown-ups in their place.
  final bool isHome;

  /// Where the town is kept (the phone and the server); null keeps
  /// nothing.
  final TownRepository? repository;
  final String? childId;

  /// The child's band, A–D. Null: from [childGrade], else B.
  final String? band;

  /// The child's age and school grade (a setup year id, `year_2`).
  final Future<({int? age, String? year})> Function()? childGrade;

  /// For trying things out: a new town opens with the mayor's house built.
  final bool startInTown;

  /// How long a town day lasts before sunset; [dayFor], when given and
  /// answering, says instead (the grown-up's setting for this child).
  final Duration dayLength;
  final Future<Duration> Function()? dayFor;

  /// The day in two sittings, with a rest halfway (the v5 demo).
  final bool restHalfway;

  /// New land is bought with coins and three tricky questions.
  final bool buyLand;

  /// The demo's first day after the house: basket, post, garden.
  final bool firstDay;

  /// The grown-up's settings for how the town speaks and looks; null: it
  /// reads everything aloud, at the usual sizes.
  final Future<TownHelps> Function()? helpsFor;

  /// For trying a site check out: carts, pegs or planks.
  final String? tryCheck;
  final DateTime Function()? now;

  /// Question spec v0.6 parts the server has turned on.
  final TownSpec spec;

  @override
  State<TownScreen> createState() => TownScreenState();
}

class TownScreenState extends State<TownScreen> with WidgetsBindingObserver {
  TownGame? _game;
  TownFlow? _flow;
  var ui = TownUi();
  bool _dawning = false;
  final _helperKey = GlobalKey();
  double _lastScale = 1;

  // a grown-up looking in
  bool _reached = true;
  double _cardHeight = 0;
  // the top bar as laid out: its back key and the phone's text size make it
  // taller than a fixed guess, and the plate and the bond go under it
  double _topBarHeight = 64;
  String? _caption;
  bool _captionOn = false;
  Timer? _captionTimer;

  // the idle hand (the demo's nudge): after a while with nothing tapped
  // on the open map, a hand points at Build
  static const _idleAfter = Duration(seconds: 8);
  Timer? _idleTimer;
  bool _idle = false;

  /// The app went to the background; back again mid-build, the child is
  /// asked to keep going or go home (Hard, 30 Dec).
  bool _away = false;
  bool _welcomeBack = false;

  /// Back pressed on the town that is Home: leave the app, or stay.
  bool _leaving = false;

  /// The phone's Back (Hard, 30 Dec): a question answers it; in a build,
  /// the build's own back; a town that isn't Home goes Home; the town
  /// that is Home asks before the app closes. A sheet waits on its own
  /// buttons.
  void _back() {
    if (_welcomeBack || _leaving) {
      setState(() => _leaving = false);
      return;
    }
    if (ui.sheetOpen) return;
    if (ui.onBack case final back?) {
      back();
      return;
    }
    if (!widget.isHome) {
      widget.onHome();
      return;
    }
    setState(() => _leaving = true);
  }

  AppLifecycleState _life = AppLifecycleState.resumed;

  void _touched() {
    _idleTimer?.cancel();
    if (_idle) setState(() => _idle = false);
    if (widget.visitOf != null) return;
    _idleTimer = Timer(_idleAfter, _idleCheck);
  }

  void _idleCheck() {
    if (!mounted) return;
    final free =
        ui.tabBar &&
        !ui.sheetOpen &&
        ui.helper == null &&
        !ui.building &&
        !ui.buildLite &&
        !ui.sunset &&
        !ui.goodnight;
    if (!free) {
      _idleTimer = Timer(_idleAfter, _idleCheck);
      return;
    }
    // said once per wait, and only with the app in front (Hard, 30 Dec)
    final first = !_idle;
    setState(() => _idle = true);
    if (first && _life == AppLifecycleState.resumed) {
      ui.say('Tap Build to keep going!');
    }
  }

  TownFlow? get flow => _flow;
  TownGame? get game => _game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.repository?.paused.addListener(_pausedChanged);
    _open();
    _touched();
  }

  Future<void> _open() async {
    final sprites = await TownSprites.open();
    final content = await TownContent.load();
    final repo = widget.repository;
    final visiting = widget.visitOf != null;
    final child = widget.childId;
    Map<String, Object?>? kept;
    var reached = true;
    if (repo != null && visiting && child != null) {
      // read only: looking writes nothing and sends nothing
      final got = await repo.look(child);
      kept = got.state;
      reached = got.reached;
    } else if (repo != null) {
      kept = (await repo.load(child)).state;
    }
    var band = widget.band;
    // the school grade's band (point 17): the band, unless one was given,
    // and the highest the child is ever served; with tricky_one, the
    // "Tricky one"'s limit too
    String? grade;
    var kindergarten = false;
    if (!visiting &&
        widget.childGrade != null &&
        (band == null || widget.spec.trickyOne)) {
      try {
        final c = await widget.childGrade!().timeout(
          const Duration(seconds: 3),
        );
        // a child with no grade keeps the band their age gives
        grade = gradeBand(c.year) ?? content.bandForAge(c.age);
        kindergarten = _yearId(c.year) == 'kindergarten';
      } on Object {
        // not known just now: below
      }
    }
    band ??= grade;
    // not known (no internet): what it was last time, else the middle one
    band ??= TownSkills.startOf(kept?['skills']) ?? 'B';
    if (!visiting && widget.helpsFor != null) {
      try {
        final h = await widget.helpsFor!().timeout(const Duration(seconds: 5));
        ui
          ..readAloud = h.readAloud
          ..biggerKeys = h.biggerKeys
          ..barPatterns = h.barPatterns;
      } on Object {
        // not known just now: Bramble reads aloud, as the town starts
        ui.readAloud = true;
      }
    }
    var day = widget.dayLength;
    if (!visiting && widget.dayFor != null) {
      try {
        day = await widget.dayFor!().timeout(const Duration(seconds: 5));
      } on Object {
        // not known just now: the usual day
      }
    }
    if (!mounted) return;
    final game = TownGame(sprites);
    ui
      ..spec = widget.spec
      ..band = band;
    final pad = MediaQuery.paddingOf(context);
    final flow =
        TownFlow(
            game: game,
            ui: ui,
            content: content,
            band: band,
            grade: grade,
            kindergarten: kindergarten,
            dayLength: day,
            restHalfway: widget.restHalfway,
            buyLand: widget.buyLand,
            firstDay: widget.firstDay,
            tryCheck: widget.tryCheck,
            startInTown: widget.startInTown,
            // the screen's latest callbacks, not the first build's: the router
            // rebuilds the page, and a context kept from then is gone (going from
            // it broke the app: "_dependents.isEmpty", 29 Dec)
            onLeaveTown: () => widget.onHome(),
            pickLook: widget.onPickLook == null
                ? null
                : () => widget.onPickLook!(),
            mayorFace: widget.mayorFace,
            townIsHome: widget.isHome,
            saved: kept,
            onSave: repo == null || visiting
                ? null
                : (s) => repo.save(widget.childId, s),
            valley: repo == null || visiting
                ? null
                : () => repo.valley(widget.childId),
            visiting: visiting,
            now: widget.now,
          )
          // the phone's edges known from the start: the first build is laid out
          // below the top bar, not under it and then moved (Hard, 30 Dec)
          ..safeTop = pad.top
          ..safeBottom = pad.bottom;
    _reached = reached;
    game.onTick = flow.tick;
    flow.onNewDay = _newDay;
    unawaited(game.kitReady.then((_) => flow.kitReady()));
    setState(() {
      _game = game;
      _flow = flow;
    });
    // once the game knows its size
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      flow.start();
      if (_paused) _pausedChanged();
    });
  }

  /// Leaving the app: keep the town now, and send it; town time stops
  /// while the app is away. Back again: it runs on, and a new day (the
  /// app left open overnight) is a new morning.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _life = state;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _flow?.save();
      _flow?.pause();
      // the app left: its line stops too (Hard, 30 Dec)
      ui.hush();
      _away = true;
      unawaited(widget.repository?.flush());
    } else if (state == AppLifecycleState.resumed) {
      final midBuild = ui.building || ui.buildLite || ui.panelOn;
      if (_away && midBuild && !_paused && mounted) {
        setState(() => _welcomeBack = true);
        ui.say('Welcome back! Shall we keep going?');
      }
      _away = false;
      if (!_paused) {
        _flow?.resume();
      } else {
        // a grown-up may have agreed again, on this phone or another
        unawaited(widget.repository?.valley(widget.childId));
      }
    }
  }

  /// Consent was withdrawn (ACC-03): nothing more is played or kept until
  /// a grown-up agrees again.
  bool get _paused => widget.repository?.paused.value ?? false;

  void _pausedChanged() {
    if (!mounted) return;
    setState(() {});
    if (_paused) {
      ui.hush();
      _flow?.pause();
    } else {
      _flow?.resume();
    }
  }

  /// A new day began with the town still open: yesterday is kept as
  /// yesterday's, and the town opens afresh, as it would from a cold
  /// start (the day's time from nothing, no night, the way in again).
  Future<void> _newDay() async {
    final old = _flow;
    if (old == null || _dawning || !mounted) return;
    _dawning = true;
    old.dispose();
    final was = ui;
    setState(() {
      _game = null;
      _flow = null;
      ui = TownUi();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => was.dispose());
    try {
      await _open();
    } finally {
      _dawning = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _captionTimer?.cancel();
    _idleTimer?.cancel();
    widget.repository?.paused.removeListener(_pausedChanged);
    _flow?.dispose();
    unawaited(widget.repository?.flush());
    ui.dispose();
    super.dispose();
  }

  /// Someone looking in tapped the map: what is there, in words, for a
  /// moment.
  void _nameAt(Offset p) {
    final name = _flow?.nameAt(p);
    _captionTimer?.cancel();
    setState(() {
      if (name != null) _caption = name;
      _captionOn = name != null;
    });
    if (name != null) {
      _captionTimer = Timer(const Duration(milliseconds: 2600), () {
        if (mounted) setState(() => _captionOn = false);
      });
    }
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
    final moved = (flow.safeTop - safeTop).abs() > 0.5;
    flow
      ..safeTop = safeTop
      ..safeBottom = safeBottom;
    if (moved && ui.building && !ui.buildLite) flow.layoutSite();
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
    ui
      // the town's lines are Grandpa Bramble's, in his own voice
      ..speaker = voice?.sayAsBramble
      // Ollie and Nana Rosa in theirs
      ..speakerAs = voice?.sayAs
      ..silencer = voice?.stop
      ..waker = voice?.wake
      ..speaking = voice?.speaking;
    // the town fades in over the sky it waited on, never pops; the
    // phone's Back is the town's to answer
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: game == null || flow == null
            ? const ColoredBox(
                key: ValueKey('town-sky'),
                color: TownColors.water,
                child: SizedBox.expand(),
              )
            : KeyedSubtree(
                key: const ValueKey('town-open'),
                child: _town(context, game, flow),
              ),
      ),
    );
  }

  Widget _town(BuildContext context, TownGame game, TownFlow flow) {
    final pad = MediaQuery.paddingOf(context);
    final sat = pad.top, sab = pad.bottom;
    final visitOf = widget.visitOf;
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
            // a build from the catalogue: the plate beside the picture, in
            // the space the stage gives; the mayor's house: under the top bar
            final stage = ui.buildLite ? ui.stage : null;
            final avail = stage != null
                ? stage.bottom - stage.top
                : size.height - panelH - 10 - (sat + 14 + _topBarHeight);
            final view = ui.plate;
            var compact = true;
            var fit = 1.0;
            var plateTop = sat + 14 + _topBarHeight;
            if (view != null) {
              final full = BarPlate.naturalHeight(view, false);
              compact = !ui.helped || avail / full < (small ? 0.75 : 0.92);
              final natural = BarPlate.naturalHeight(view, compact);
              fit = (avail / natural).clamp(0.55, 1.0);
              if (stage != null) {
                // level with the picture's middle
                plateTop = math.max(
                  stage.top,
                  stage.centre.dy - natural * fit / 2,
                );
              }
            }
            final bfit = (avail / 254).clamp(0.55, 0.78);
            final wash = ui.wash;
            return Listener(
              onPointerDown: (_) => _touched(),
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
                            if (!game.town.visible) return;
                            if (visitOf != null) {
                              _nameAt(d.localPosition);
                            } else {
                              flow.tapMap(d.localPosition);
                            }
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
                          child: CustomPaint(
                            painter: WashPainter(wash.center, wash.radius),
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
                          // faded away, it takes no taps
                          child: IgnorePointer(
                            ignoring: !ui.siteCheckOn,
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
                            visiting: visitOf != null,
                            isHome: widget.isHome,
                            onCoins: flow.tapCoins,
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
                      // clear of the tab bar, or of the card of someone
                      // looking in
                      bottom: visitOf != null
                          ? sab + 22 + _cardHeight
                          : sab + (ui.zoomUp ? 112 : 24),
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
                    // tab bar (the child's; not there for someone looking in)
                    if (visitOf == null)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: sab + 10,
                        child: AnimatedSlide(
                          offset: Offset(0, ui.tabBar ? 0 : 1.6),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutBack,
                          child: TownTabBar(
                            flow: flow,
                            home: !widget.isHome,
                            point: _idle,
                          ),
                        ),
                      ),
                    // a grown-up looking in: whose town, and what is in it
                    if (visitOf != null) ...[
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: sab + 10,
                        child: SizeReporter(
                          onChange: (s) {
                            if (mounted && s.height != _cardHeight) {
                              setState(() => _cardHeight = s.height);
                            }
                          },
                          child: VisitCard(
                            name: visitOf,
                            made: flow.made,
                            reached: _reached,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 76,
                        right: 76,
                        bottom: sab + 22 + _cardHeight,
                        child: IgnorePointer(
                          child: AnimatedSlide(
                            offset: Offset(0, _captionOn ? 0 : 0.3),
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: AnimatedOpacity(
                              opacity: _captionOn ? 1 : 0,
                              duration: const Duration(milliseconds: 220),
                              child: Center(
                                child: VisitCaption(text: _caption ?? ''),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    // bar plate and number bond
                    if (view != null)
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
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
                                    patterns: ui.barPatterns,
                                    blockBars: ui.spec.blockBars,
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
                            child: SizeReporter(
                              onChange: (s) {
                                if (mounted && s.height != _topBarHeight) {
                                  setState(() => _topBarHeight = s.height);
                                }
                              },
                              child: LessonTopBar(ui: ui),
                            ),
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
                              maxHeight: switch (ui.ctrls) {
                                // typed worked steps: the sheet grows until
                                // the scene is down to 120 (kit 3.6), and
                                // the blocks of tap and count take its place
                                StepCtrls(slot: _?, :final count) =>
                                  LessonPanel.stepsSheet(
                                    size.height,
                                    sat,
                                    counting: count != null,
                                  ),
                                // a typed answer: the pad stays on screen
                                // with a hint open, the scene down to 120
                                // at the least (kit 3.6, D-2026-12-24-06)
                                SlotCtrls() => math.max(
                                  LessonPanel.stepsSheet(size.height, sat),
                                  size.height * (small ? 0.7 : 0.64),
                                ),
                                _ => size.height * (small ? 0.7 : 0.64),
                              },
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
                        child: const ColoredBox(color: Fv.creamHi),
                      ),
                    ),
                    // the way in: the town's name, while the camera comes down
                    if (widget.isHome && !ui.goodnight)
                      Arrival(
                        // its own key: chrome coming and going around it
                        // must never start it again
                        key: const ValueKey('arrival'),
                        safeTop: sat,
                        hour: (widget.now ?? DateTime.now)().hour,
                        town: ui.townName,
                      ),
                    // night falls with a fade (Goodnight's own), and lifts
                    // with one
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: !ui.goodnight
                          ? const SizedBox.shrink()
                          : Goodnight(
                              safeTop: sat,
                              safeBottom: sab,
                              hidden: ui.grown,
                              // the hold is only the first half of the grown-up
                              // gate (ON-09): it goes on to the passcode, then the
                              // Family area, never straight to a report
                              onHold: widget.onHome,
                              onHome: widget.onHome,
                              isHome: widget.isHome,
                              town: ui.townName,
                              resting: ui.resting,
                            ),
                    ),
                    // the bottom sheet, over everything
                    SheetHost(ui: ui, safeBottom: sab, maxHeight: size.height),
                    // back from another app mid-build: keep going, or home;
                    // Back on the town that is Home: leave, or stay
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _welcomeBack
                          ? TownQuestion(
                              key: const ValueKey('welcome-back'),
                              title: 'Welcome back!',
                              line: 'Shall we keep going?',
                              yes: 'Keep going',
                              no: 'Home',
                              onYes: () {
                                ui.hush();
                                setState(() => _welcomeBack = false);
                              },
                              onNo: () {
                                ui.hush();
                                setState(() => _welcomeBack = false);
                                widget.onHome();
                              },
                            )
                          : _leaving
                          ? TownQuestion(
                              key: const ValueKey('leave-app'),
                              title: 'Leave Auramath?',
                              line: 'Your town is kept for next time.',
                              yes: 'Stay',
                              no: 'Leave',
                              onYes: () => setState(() => _leaving = false),
                              onNo: () {
                                setState(() => _leaving = false);
                                _flow?.save();
                                unawaited(SystemNavigator.pop());
                              },
                            )
                          : const SizedBox.shrink(),
                    ),
                    // paused by a grown-up: over all of it
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _paused
                          ? LessonsPausedView(
                              onOk: widget.onHome,
                              okLabel: widget.isHome ? 'Family area' : null,
                            )
                          : const SizedBox.shrink(),
                    ),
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

/// Everything faded but a circle round the build.
class WashPainter extends CustomPainter {
  WashPainter(this.center, this.radius);
  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.max(1.0, radius);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x00F3F8EE), Color(0x00F3F8EE), Color(0xF2F3F8EE)],
          stops: [0, 0.78, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  @override
  bool shouldRepaint(WashPainter old) =>
      old.center != center || old.radius != radius;
}

/// Point 17 (D-2026-12-24-19): 1st to 4th grade play bands A to D (numbers
/// to 20, 100, 999 and 10,000); Kindergarten plays 1st grade's (A, up to
/// 10 first), 5th grade 4th grade's (D); null for none. [year] is a setup
/// year id (`year_2`), or as an older child was saved ("Year 2").
String? gradeBand(String? year) {
  return switch (_yearId(year)) {
    'kindergarten' || 'year_1' => 'A',
    'year_2' => 'B',
    'year_3' => 'C',
    'year_4' || 'year_5' => 'D',
    _ => null,
  };
}

String? _yearId(String? year) =>
    year == null || year.startsWith('year_') ? year : yearIdFrom(year);
