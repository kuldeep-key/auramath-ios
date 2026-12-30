import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../flow/town_ui.dart' show BtnKind;
import 'town_kit.dart';

// The mayor card (the farm valley kit's "Mayor card" page): the level
// ring around the mayor's face, the "Level N" pill, what comes next on
// blue paper, the Learning Garden and the trophy shelf. Decided 24 Dec
// (D-2026-12-24-11): the level ring follows the design. Still kept: no
// ranking, no days counted, no coins left to earn, and nothing not yet
// earned looks like a loss.

/// A deed the child does in town: each moves the level ring on.
/// [did] finishes "Because you …" on the morning a new level shows.
typedef Deed = ({
  String id,
  String icon,
  String label,
  String line,
  String did,
});

const levelDeeds = <Deed>[
  (
    id: 'house',
    icon: '🏠',
    label: 'Your house',
    line: 'Build the mayor’s house in {town}.',
    did: 'built your house',
  ),
  (
    id: 'post',
    icon: '📮',
    label: 'Helping Ollie',
    line: 'Ollie needs help sorting the post.',
    did: 'helped Ollie with the post',
  ),
  (
    id: 'garden',
    icon: '🌷',
    label: 'Maria’s garden',
    line: 'Maria would love a garden to grow in.',
    did: 'made Maria’s garden',
  ),
  (
    id: 'home',
    icon: '🏡',
    label: 'A family home',
    line: 'A new family needs a home in {town}.',
    did: 'built a home for a new family',
  ),
  (
    id: 'land',
    icon: '🧭',
    label: 'New land',
    line: 'There is more land to explore past the hills.',
    did: 'explored new land',
  ),
  (
    id: 'night',
    icon: '🌙',
    label: 'Saying goodnight',
    line: 'Say goodnight to {town} at the end of your day.',
    did: 'said goodnight to {town}',
  ),
];

/// The mayor's titles, one for each level (Level N is the title's place
/// in this list, J6 §6.4): words for what the mayor does, never ability.
const mayorTitles = [
  'New mayor',
  'Busy mayor',
  'Builder mayor',
  'Valley mayor',
];

/// Deeds done, of the six.
int _done(Set<String> deeds) =>
    levelDeeds.where((d) => deeds.contains(d.id)).length;

/// The mayor's level, 1 to 4: two deeds to each level, and the last
/// level once all six are done. Only ever rises: deeds are kept for good.
int mayorLevel(Set<String> deeds) => math.min(4, 1 + _done(deeds) ~/ 2);

/// The mayor's title, from the deeds done.
String mayorTitle(Set<String> deeds) => mayorTitles[mayorLevel(deeds) - 1];

/// How full the level ring is, 0 to 1: the way through this level to the
/// next, and full at the last level.
double ringFill(Set<String> deeds) {
  if (mayorLevel(deeds) == mayorTitles.length) return 1;
  return (_done(deeds) % 2) / 2;
}

/// A plant in the Learning Garden, one for each kind of question.
typedef Plant = ({String kind, String stage});

/// A trophy, earned.
typedef Trophy = ({String icon, String name});

/// The level ring (kit "Level ring, mayor card"): the mayor's face in a
/// brown ring that fills with butter. 120 wide with a face of 96 and a
/// line of 10, or 104, 84 and 8 on a small phone. The "Level N" pill sits
/// on the ring's lower edge. The fill grows smoothly when it changes.
class LevelRing extends StatelessWidget {
  const LevelRing({
    super.key,
    required this.fill,
    required this.level,
    this.face,
    this.small = false,
  });

  final double fill;
  final int level;
  final Widget Function(double size)? face;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 104.0 : 120.0;
    final inner = small ? 84.0 : 96.0;
    final line = small ? 8.0 : 10.0;
    return Semantics(
      label: 'Level $level',
      child: ExcludeSemantics(
        child: SizedBox(
          key: const ValueKey('mayor-face'),
          width: size,
          height: size + 14,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: fill.clamp(0, 1)),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (_, f, child) => CustomPaint(
                  key: const ValueKey('level-ring'),
                  painter: _RingPainter(f, line),
                  child: child,
                ),
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Center(
                    child: ClipOval(
                      child: Container(
                        width: inner,
                        height: inner,
                        color: Fv.pictureWell,
                        alignment: Alignment.center,
                        child: FittedBox(
                          child:
                              face?.call(inner * 0.8) ??
                              const Text('🙂', style: TextStyle(fontSize: 40)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // the pill, centred on the ring's lower edge
              Positioned(
                top: size - 14,
                child: Container(
                  key: const ValueKey('level-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Fv.leaf,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: Fv.creamHi, width: 2),
                  ),
                  child: Text(
                    'Level $level',
                    style: Fv.small.copyWith(
                      color: Fv.creamHi,
                      fontWeight: FontWeight.w900,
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
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fill, this.line);
  final double fill;
  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(
      line / 2,
      line / 2,
      size.width - line,
      size.height - line,
    );
    canvas.drawOval(r, Paint()..color = Fv.creamHi);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = line
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, stroke..color = Fv.ink3);
    if (fill >= 0.999) {
      canvas.drawArc(r, 0, math.pi * 2, false, stroke..color = Fv.butter);
    } else if (fill > 0) {
      canvas.drawArc(
        r,
        -math.pi / 2,
        math.pi * 2 * fill,
        false,
        stroke..color = Fv.butter,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fill != fill || old.line != line;
}

/// The trophy shelf (kit "Trophy shelf"): won trophies in order, then one
/// empty place on a wooden board, and one line under it saying what
/// finds the next. All won: no empty place and no line.
class TrophyShelf extends StatelessWidget {
  const TrophyShelf({super.key, required this.trophies, this.next});
  final List<Trophy> trophies;

  /// What finds the next trophy, in words (null: all won).
  final String? next;

  @override
  Widget build(BuildContext context) => Semantics(
    label: [
      if (trophies.isEmpty) 'No trophies yet',
      for (final t in trophies) t.name,
      if (next case final n?) 'Next: $n',
    ].join('. '),
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              for (final t in trophies)
                Container(
                  key: ValueKey('trophy-${t.name}'),
                  width: 64,
                  height: 80,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Fv.pictureWell,
                    borderRadius: BorderRadius.circular(Fv.rKey),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(t.icon, style: const TextStyle(fontSize: 30)),
                      FittedBox(
                        child: Text(
                          t.name,
                          style: Tk.text(11, weight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              if (next != null)
                Container(
                  key: const ValueKey('trophy-next'),
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: Fv.shade,
                    shape: BoxShape.circle,
                    border: Border.all(color: Fv.line, width: 2.5),
                  ),
                  alignment: Alignment.center,
                  child: Text('?', style: Fv.heading.copyWith(color: Fv.ink3)),
                ),
            ],
          ),
          Container(
            height: 8,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              gradient: Fv.woodFace,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          if (next case final n?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Next: $n', style: Fv.small),
            ),
        ],
      ),
    ),
  );
}

class MayorCardSheet extends StatelessWidget {
  const MayorCardSheet({
    super.key,
    required this.town,
    required this.deeds,
    required this.plants,
    required this.trophies,
    required this.onOk,
    this.stickers,
    this.lanterns,
    this.face,
    this.onPickLook,
    this.voiceOn,
    this.onVoice,
    this.nextTrophy,
    this.coins,
  });

  /// The child's coins, shown as a number under the name (D-2026-12-24-11);
  /// null leaves them out.
  final int? coins;

  /// What finds the next trophy, in words (null: all won).
  final String? nextTrophy;

  /// The mayor's own look, drawn at a size (null: a plain face).
  final Widget Function(double size)? face;

  /// "Pick another look": closes the card and opens the look picker.
  final VoidCallback? onPickLook;

  /// The child's voice switch, as on the town's speaker key (null: none).
  final bool? voiceOn;
  final ValueChanged<bool>? onVoice;

  /// The Scrapbook: a sticker for each townsperson helped. Null leaves
  /// the Scrapbook out (handoff 6: not in version one unless switched on).
  final List<({String pic, String who})>? stickers;

  /// This week's lanterns lit, 0 to 4: a lantern for each day in town.
  /// Unlit ones are just waiting, never shown as missed. Null leaves the
  /// lanterns out (handoff 2: behind a switch that starts off).
  final int? lanterns;

  final String town;
  final Set<String> deeds;
  final List<Plant> plants;
  final List<Trophy> trophies;
  final VoidCallback onOk;

  static String plantPic(String stage) => switch (stage) {
    'golden' => '🌻',
    'flower' => '🌷',
    _ => '🌱',
  };

  static String plantWord(String stage) => switch (stage) {
    'golden' => 'golden',
    'flower' => 'in flower',
    _ => 'a sprout',
  };

  /// The first deed not yet done (null: all done).
  Deed? get _next => [
    for (final d in levelDeeds)
      if (!deeds.contains(d.id)) d,
  ].firstOrNull;

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Text(title, style: Fv.label),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            // the mayor's look in the level ring (kit "Level ring, mayor
            // card"; the small one on a small phone)
            LevelRing(
              fill: ringFill(deeds),
              level: mayorLevel(deeds),
              face: face,
              small: box.maxWidth < 360,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mayorTitle(deeds), style: Fv.title),
                  Text(
                    'Mayor of $town',
                    style: Tk.text(
                      16,
                      weight: FontWeight.w700,
                      color: Tk.muted,
                    ),
                  ),
                  if (coins case final c?)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        key: const ValueKey('mayor-coins'),
                        padding: const EdgeInsets.fromLTRB(6, 3, 10, 3),
                        decoration: BoxDecoration(
                          color: Fv.butterSoft,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Fv.butterLip, width: 1.5),
                        ),
                        child: Text(
                          '🪙 $c ${c == 1 ? 'coin' : 'coins'}',
                          style: Fv.small.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (_next case final next?) ...[
        const SizedBox(height: 14),
        // what comes next (kit "Next unlock": a picture on blue paper, the
        // name and one line; never how many coins are left)
        Semantics(
          container: true,
          label: 'Next: ${next.label}. ${next.line.replaceAll('{town}', town)}',
          child: ExcludeSemantics(
            child: Container(
              key: const ValueKey('road-next'),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: Fv.cardFace,
                borderRadius: BorderRadius.circular(Fv.rControl),
                boxShadow: const [
                  BoxShadow(color: Fv.creamLipStrong, offset: Offset(0, 3)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Fv.markSecond,
                      borderRadius: BorderRadius.circular(Fv.rKey),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      next.icon,
                      style: const TextStyle(fontSize: 38),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(next.label, style: Fv.heading),
                        const SizedBox(height: 2),
                        Text(
                          next.line.replaceAll('{town}', town),
                          style: Fv.small.copyWith(color: Fv.ink2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      _section('My Learning Garden'),
      if (plants.isEmpty)
        Text(
          'Your first seeds go in when you build.',
          style: Tk.text(15, weight: FontWeight.w700, color: Tk.muted),
        )
      else
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final p in plants)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Fv.leafSoft,
                  borderRadius: BorderRadius.circular(Fv.rKey),
                ),
                child: Text(
                  '${plantPic(p.stage)} ${p.kind}',
                  style: Tk.text(15, weight: FontWeight.w800),
                ),
              ),
          ],
        ),
      if (lanterns case final lanterns?) ...[
        _section('This week’s lanterns'),
        Semantics(
          label: lanterns >= 4
              ? 'All the lanterns are lit: a lantern festival!'
              : 'Each day in town lights a lantern.',
          child: ExcludeSemantics(
            child: Row(
              children: [
                for (var k = 0; k < 4; k++)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: k < lanterns ? 1 : 0.3,
                      child: Text(
                        '🏮',
                        key: ValueKey('lantern-$k'),
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    lanterns >= 4
                        ? 'Lantern festival!'
                        : 'Each day in town lights one.',
                    style: Tk.text(
                      14,
                      weight: FontWeight.w700,
                      color: Tk.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      if (stickers case final stickers?) ...[
        _section('My Scrapbook'),
        if (stickers.isEmpty)
          Text(
            'Help someone in town to get your first sticker!',
            style: Tk.text(15, weight: FontWeight.w700, color: Tk.muted),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final s in stickers)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Fv.butterSoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: Fv.butterLip, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(s.pic, style: const TextStyle(fontSize: 26)),
                    ),
                    const SizedBox(height: 2),
                    Text(s.who, style: Tk.text(12, weight: FontWeight.w800)),
                  ],
                ),
            ],
          ),
      ],
      _section('My trophies'),
      TrophyShelf(trophies: trophies, next: nextTrophy),
      const SizedBox(height: 16),
      if (onPickLook case final pick?) ...[
        TownBtn(
          'Pick another look',
          key: const ValueKey('mayor-look'),
          kind: BtnKind.white,
          onTap: pick,
        ),
        const SizedBox(height: 12),
      ],
      if (voiceOn case final on?) ...[
        Container(
          padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
          decoration: BoxDecoration(
            color: Fv.creamHi,
            borderRadius: BorderRadius.circular(Fv.rKey),
            border: Border.all(color: Fv.creamEdge, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: ExcludeSemantics(child: Text('Voice', style: Fv.label)),
              ),
              Semantics(
                label: 'Voice',
                child: Switch(
                  key: const ValueKey('mayor-voice'),
                  value: on,
                  activeTrackColor: Fv.leaf,
                  onChanged: onVoice,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      TownBtn('Back to my town', onTap: onOk, wide: true),
    ],
  );
}
