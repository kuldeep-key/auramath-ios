import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/farm_backdrop.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/speak_button.dart' show ReadAloud;
import '../data/town_content.dart' show restFor;
import '../data/town_names.dart';
import 'town_kit.dart';

/// What the child's Home needs to know about their town.
typedef TownHomeInfo = ({
  /// The child's nickname, if the grown-up gave one.
  String? nickname,

  /// The town's name; null for a mayor who has not arrived yet.
  String? town,

  /// Night fell in town today: no play until tomorrow.
  bool night,

  /// Today's rest was taken, and the day is not over.
  bool rested,

  /// The rest is still on: the town opens again at the end of it, not
  /// straight away (Hard, 30 Dec: leaving and coming back skipped it).
  bool resting,
});

/// Reads the town as this phone keeps it: its name, and how today went.
TownHomeInfo townHomeInfo(
  Map<String, Object?>? state, {
  String? nickname,
  DateTime? now,
}) {
  if (state == null || state['introSeen'] != true) {
    return (
      nickname: nickname,
      town: null,
      night: false,
      rested: false,
      resting: false,
    );
  }
  final id = state['town'];
  final own = state['ownName'];
  final name = id == ownTownId && own is String
      ? own
      : townNameOf(id is String ? id : null) ?? defaultTownName;
  final day = state['day'];
  final t = now ?? DateTime.now();
  final today =
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  final isToday = day is Map && day['date'] == today;
  final rested = isToday && day['rested'] == true && day['night'] != true;
  final at = isToday ? day['restedAt'] : null;
  return (
    nickname: nickname,
    town: name,
    night: isToday && day['night'] == true,
    rested: rested,
    resting:
        rested &&
        at is num &&
        t.difference(DateTime.fromMillisecondsSinceEpoch(at.toInt())) < restFor,
  );
}

/// The child's Home with the town on (the v5 demo's sky splash and home):
/// the wordmark, a line that fits the moment, and one big button that
/// flies down into the town. After goodnight there is no button: the town
/// is asleep until tomorrow. The grown-ups' key is a people icon held for
/// three seconds, never a padlock (BAN-05).
class TownHomeScreen extends StatefulWidget {
  const TownHomeScreen({
    super.key,
    required this.info,
    required this.onGo,
    required this.onGrownUps,
    this.face,
  });

  final Future<TownHomeInfo> Function() info;

  /// The child's mayor at a size; a smile when none is given.
  final Widget Function(double size)? face;
  final VoidCallback onGo;
  final VoidCallback onGrownUps;

  @override
  State<TownHomeScreen> createState() => _TownHomeScreenState();
}

class _TownHomeScreenState extends State<TownHomeScreen>
    with TickerProviderStateMixin {
  TownHomeInfo? _info;
  bool _flying = false;
  late final AnimationController _hold =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            _hold.value = 0;
            _held = true;
            widget.onGrownUps();
          }
        });

  /// The hold just opened the way: the tap its release makes does not
  /// open it again.
  bool _held = false;

  /// A tap opens the way to the passcode too (Hard, 30 Dec: the pill
  /// looked like a button and did nothing); the passcode is the gate.
  void _grownUpsTap() {
    if (_held) {
      _held = false;
      return;
    }
    _hold.value = 0;
    widget.onGrownUps();
  }

  late final _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    TownHomeInfo info;
    try {
      info = await widget.info();
    } on Object {
      info = (
        nickname: null,
        town: null,
        night: false,
        rested: false,
        resting: false,
      );
    }
    if (!mounted) return;
    setState(() => _info = info);
    final b = _button(info);
    ReadAloud.maybeOf(
      context,
    )?.sayAsBramble(b == null ? _line(info) : '${_line(info)} Tap $b.');
  }

  @override
  void dispose() {
    _hold.dispose();
    _fly.dispose();
    super.dispose();
  }

  Widget _face(double size) =>
      widget.face?.call(size) ??
      Text('🙂', style: TextStyle(fontSize: size * 0.6));

  static String _mayor(TownHomeInfo i) =>
      i.nickname == null || i.nickname!.isEmpty
      ? 'Mayor'
      : 'Mayor ${i.nickname}';

  static String _line(TownHomeInfo i) {
    if (i.town == null) return 'A little town that grows when you do math.';
    if (i.night) return 'Goodnight, ${_mayor(i)}! See you tomorrow.';
    if (i.resting) return '${i.town} is resting. Come back a little later!';
    if (i.rested) return 'The sun is still up in ${i.town}!';
    return '${i.town} missed you, ${_mayor(i)}!';
  }

  static String? _button(TownHomeInfo i) {
    if (i.town == null) return 'Let’s fly in';
    if (i.night || i.resting) return null;
    if (i.rested) return 'Keep going';
    return 'Fly down to my town';
  }

  /// Where the mayor's picture sits, so the flight starts from there.
  final _faceKey = GlobalKey();
  Rect? _faceFrom;

  Future<void> _go() async {
    if (_flying) return;
    final box = _faceKey.currentContext?.findRenderObject() as RenderBox?;
    final from = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() {
      _flying = true;
      _faceFrom = from;
    });
    if (!calmMotion(context)) await _fly.forward();
    if (mounted) widget.onGo();
  }

  Widget _mayorDisc({Key? key}) => Container(
    key: key,
    width: 148,
    height: 148,
    decoration: BoxDecoration(
      color: Fv.pictureWell,
      shape: BoxShape.circle,
      border: Border.all(color: Fv.creamHi, width: 6),
      boxShadow: Fv.cardShadow,
    ),
    alignment: Alignment.center,
    clipBehavior: Clip.antiAlias,
    child: _face(128),
  );

  /// The mayor on the way down at [v] (0..1) of the flight: from where
  /// the picture was, down towards the valley, growing as the town
  /// comes up to meet them, and only fading at the very end.
  Widget _flyingMayor(Rect from, Size screen, double v) {
    final e = Curves.easeInOutCubic.transform(v);
    final to = Offset(screen.width / 2, screen.height * 0.72);
    final c = Offset.lerp(from.center, to, e)!;
    // a little lift before the drop, as a jump off
    final lift = v < 0.3 ? -30 * math.sin(math.pi * v / 0.3) : 0.0;
    final s = 1 + 0.35 * e;
    return Positioned(
      left: c.dx - from.width / 2,
      top: c.dy - from.height / 2 + lift,
      width: from.width,
      height: from.height,
      child: IgnorePointer(
        child: Opacity(
          opacity: (1 - (v - 0.85) / 0.15).clamp(0.0, 1.0),
          child: Transform.scale(scale: s, child: _mayorDisc()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: AnimatedBuilder(
        animation: _fly,
        builder: (context, child) {
          final t = Curves.easeInCubic.transform(_fly.value);
          // the camera drops towards the valley: the sky slides up and
          // the hills grow
          return Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(decoration: BoxDecoration(gradient: farmSky)),
              Positioned(
                left: -80,
                right: -80,
                bottom: -40 - 60 * t,
                child: Transform.scale(
                  scale: 1 + 0.6 * t,
                  alignment: Alignment.bottomCenter,
                  child: const FarmHills(),
                ),
              ),
              Opacity(
                opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, -120 * t),
                  child: child,
                ),
              ),
              // the mayor goes down with the camera, into the town: the
              // words fade, the mayor doesn't
              if (_flying && _faceFrom != null)
                _flyingMayor(
                  _faceFrom!,
                  MediaQuery.sizeOf(context),
                  _fly.value,
                ),
            ],
          );
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, pad.top + 12, 20, pad.bottom + 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // the mayor's chip takes what the Grown-ups key leaves,
                  // up to 220, and its name ends in "…" (big text, long names)
                  Expanded(
                    child: info?.town == null
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 220),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                                decoration: BoxDecoration(
                                  gradient: Fv.cardFace,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Fv.creamLipStrong,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                        color: Fv.pictureWell,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      clipBehavior: Clip.antiAlias,
                                      child: _face(32),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _mayor(info!),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Fv.label,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  _GrownUpsKey(hold: _hold, onTap: _grownUpsTap),
                ],
              ),
              const Spacer(),
              // the mayor: the look the child picked (it flies down on
              // its own, above)
              Center(
                child: Opacity(
                  opacity: _flying && _faceFrom != null ? 0 : 1,
                  child: _mayorDisc(key: _faceKey),
                ),
              ),
              const SizedBox(height: 18),
              Text('auramath', textAlign: TextAlign.center, style: Fv.wordmark),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: info == null
                    ? const SizedBox(height: 120, key: ValueKey('wait'))
                    : Column(
                        key: const ValueKey('ready'),
                        children: [
                          if (info.town != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                              decoration: BoxDecoration(
                                gradient: Fv.woodFace,
                                borderRadius: BorderRadius.circular(Fv.rKey),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Fv.woodLip,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(info.town!, style: Fv.heading),
                            ),
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                gradient: Fv.cardFace,
                                borderRadius: BorderRadius.circular(
                                  Fv.rControl,
                                ),
                                boxShadow: Fv.cardShadow,
                              ),
                              child: Text(
                                _line(info),
                                key: const ValueKey('town-home-line'),
                                textAlign: TextAlign.center,
                                style: Fv.speech,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const Spacer(flex: 3),
              if (info != null && _button(info) != null)
                TownBtn(
                  _button(info)!,
                  leading: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                  wide: true,
                  onTap: _flying ? null : _go,
                )
              else if (info != null && info.night)
                // who's playing: the town rests, and another child may
                // have a turn (the demo's), switched by a grown-up
                Container(
                  key: const ValueKey('town-home-turn'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: Fv.cardFace,
                    borderRadius: BorderRadius.circular(Fv.rControl),
                    boxShadow: Fv.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Your town is resting now. Is it someone else’s turn?',
                        textAlign: TextAlign.center,
                        style: Fv.heading,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A grown-up can switch players: tap Grown-ups at the '
                        'top.',
                        textAlign: TextAlign.center,
                        style: Fv.small,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Made with Julia’s tutoring approach',
                textAlign: TextAlign.center,
                style: Fv.small.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft clay hills at the foot of the sky.
/// The grown-ups' key: hold for three seconds (a fill shows the hold).
class _GrownUpsKey extends StatelessWidget {
  const _GrownUpsKey({required this.hold, required this.onTap});
  final AnimationController hold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'For grown-ups',
    child: GestureDetector(
      key: const ValueKey('town-home-grown-ups'),
      onTap: onTap,
      onTapDown: (_) => hold.forward(from: 0),
      onTapUp: (_) => hold.value = 0,
      onTapCancel: () => hold.value = 0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: AnimatedBuilder(
          animation: hold,
          builder: (context, child) => Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: Fv.creamHi)),
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: hold.value,
                  // a strong fill, so the hold's progress shows (Hard, 30
                  // Dec: the pale one was hard to see)
                  child: const ColoredBox(color: Fv.butter),
                ),
              ),
              child!,
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.supervisor_account_rounded,
                  size: 20,
                  color: Fv.ink,
                ),
                const SizedBox(width: 6),
                Text('Grown-ups', style: Fv.label),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
