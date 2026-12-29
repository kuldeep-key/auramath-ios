import 'package:flutter/material.dart';

import '../flow/town_ui.dart' show BtnKind;
import 'town_kit.dart';

// The mayor card and the Level road (the v5 demo's goals screen), with
// the child-safety rules over the demo: no level number, no "n of m
// stones", no ranking, and nothing not yet earned looks like a loss.

/// A deed on the Level road: each lights a stone.
typedef Deed = ({String id, String icon, String label});

const levelRoad = <Deed>[
  (id: 'house', icon: '🏠', label: 'Your house'),
  (id: 'post', icon: '📮', label: 'Helping Ollie'),
  (id: 'garden', icon: '🌷', label: 'Maria’s garden'),
  (id: 'home', icon: '🏡', label: 'A family home'),
  (id: 'land', icon: '🧭', label: 'New land'),
  (id: 'night', icon: '🌙', label: 'Saying goodnight'),
];

/// The mayor's title, from the deeds done: words, never a number.
String mayorTitle(Set<String> deeds) {
  final n = levelRoad.where((d) => deeds.contains(d.id)).length;
  return n < 2
      ? 'New mayor'
      : n < 4
      ? 'Busy mayor'
      : n < 6
      ? 'Builder mayor'
      : 'Valley mayor';
}

/// A plant in the Learning Garden, one for each kind of question.
typedef Plant = ({String kind, String stage});

/// A trophy, earned.
typedef Trophy = ({String icon, String name});

/// The road: a stone for each deed, lit when done. An unlit stone is a
/// soft dashed ring, not a grey "missing" one.
class LevelRoad extends StatelessWidget {
  const LevelRoad({super.key, required this.deeds});
  final Set<String> deeds;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'My Level road. ${[for (final d in levelRoad)
          if (deeds.contains(d.id)) d.label].join(', ')}',
    child: ExcludeSemantics(
      child: Row(
        children: [
          for (final (i, d) in levelRoad.indexed) ...[
            if (i > 0)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  color: deeds.contains(d.id) ? Fv.butter : Fv.creamEdge,
                ),
              ),
            AnimatedContainer(
              key: ValueKey('stone-${d.id}'),
              duration: const Duration(milliseconds: 300),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: deeds.contains(d.id) ? Fv.butter : Fv.creamHi,
                border: Border.all(
                  color: deeds.contains(d.id) ? Fv.butterLip : Fv.creamEdge,
                  width: 2.5,
                ),
              ),
              alignment: Alignment.center,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: deeds.contains(d.id) ? 1 : 0.35,
                child: Text(d.icon, style: const TextStyle(fontSize: 20)),
              ),
            ),
          ],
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
  });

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

  /// The first deed on the road not yet done (null: all done).
  Deed? get _next => [
    for (final d in levelRoad)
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
      Row(
        children: [
          // the mayor's look in a butter ring (the kit's mayor card; the
          // ring is whole, never a progress arc)
          Container(
            key: const ValueKey('mayor-face'),
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Fv.creamHi,
              border: Border.all(color: Fv.butter, width: 4),
            ),
            child: ClipOval(
              child: ColoredBox(
                color: Fv.pictureWell,
                child: Center(
                  child: FittedBox(
                    child:
                        face?.call(72) ??
                        const Text('🙂', style: TextStyle(fontSize: 40)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mayorTitle(deeds), style: Fv.title),
                Text(
                  'Mayor of $town',
                  style: Tk.text(16, weight: FontWeight.w700, color: Tk.muted),
                ),
              ],
            ),
          ),
        ],
      ),
      if (_next case final next?) ...[
        const SizedBox(height: 14),
        // what comes next on the road (the kit's "At Level 2 you get"
        // card, in words: no level number)
        Container(
          key: const ValueKey('road-next'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: Fv.cardFace,
            borderRadius: BorderRadius.circular(Fv.rKey),
            boxShadow: const [
              BoxShadow(color: Fv.creamLipStrong, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Fv.markSecond,
                  borderRadius: BorderRadius.circular(Fv.rKey),
                ),
                alignment: Alignment.center,
                child: Text(next.icon, style: const TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next on your road',
                      style: Fv.small.copyWith(color: Fv.leaf),
                    ),
                    Text(next.label, style: Fv.heading),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      _section('My Level road'),
      LevelRoad(deeds: deeds),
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
      if (trophies.isEmpty)
        Text(
          'Trophies are waiting to be found!',
          style: Tk.text(15, weight: FontWeight.w700, color: Tk.muted),
        )
      else
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final t in trophies)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t.icon, style: const TextStyle(fontSize: 32)),
                  Text(t.name, style: Tk.text(13, weight: FontWeight.w800)),
                ],
              ),
          ],
        ),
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
