import 'mayor_card_sheet.dart';
import 'package:flutter/material.dart';

import '../data/town_content.dart';
import '../flow/town_flow.dart';
import '../flow/town_ui.dart';
import 'town_kit.dart';

// What goes inside the bottom sheet at each point in the town's story.
// The sheet's own white, rounded, sliding surface belongs to the screen;
// these are its contents.

/// "What shall we build here?" — the first plot offers the mayor's house.
class ChooseSheet extends StatelessWidget {
  const ChooseSheet({
    super.key,
    required this.name,
    required this.pieces,
    required this.onPick,
    required this.onClose,
  });
  final String name;
  final int pieces;
  final VoidCallback onPick, onClose;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(child: SheetTitle('What shall we build here?')),
          const SizedBox(width: 8),
          CloseKey(onTap: onClose),
        ],
      ),
      Pressable(
        onTap: onPick,
        travel: 3,
        builder: (context, down) => Container(
          constraints: const BoxConstraints(minHeight: 104),
          margin: const EdgeInsets.only(bottom: 5),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: Fv.cardFace,
            borderRadius: BorderRadius.circular(Fv.rControl),
            border: Border.all(color: Fv.leaf, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Fv.creamLipStrong, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 92,
                height: 76,
                decoration: BoxDecoration(
                  color: Fv.pictureWell,
                  borderRadius: BorderRadius.circular(Fv.rKey),
                ),
                child: const CustomPaint(painter: _HouseIcon()),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, style: Tk.text(22, weight: FontWeight.w900)),
                    Text(
                      'Build it piece by piece',
                      style: Tk.text(
                        16,
                        weight: FontWeight.w700,
                        color: Tk.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _HouseIcon extends CustomPainter {
  const _HouseIcon();

  @override
  void paint(Canvas canvas, Size size) {
    // the demo's little house: viewBox -60 -70 120 90, 84 px wide
    const k = 84 / 120;
    canvas.translate(size.width / 2, size.height / 2 - (-25) * k);
    canvas.scale(k);
    void p(List<double> pts, Color fill, [Color? stroke]) {
      final path = Path()
        ..addPolygon([
          for (var i = 0; i < pts.length; i += 2) Offset(pts[i], pts[i + 1]),
        ], true);
      canvas.drawPath(path, Paint()..color = fill);
      if (stroke != null) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = stroke,
        );
      }
    }

    const edge = Color(0xFFCDBB9A);
    p([-40, 10, 0, 30, 40, 10, 0, -10], const Color(0xFF8FD16E));
    p([-30, -10, 0, 5, 0, 25, -30, 10], const Color(0xFFFFF1D6), edge);
    p([30, -10, 0, 5, 0, 25, 30, 10], const Color(0xFFF2DCB5), edge);
    p([-30, -10, -5, -48, 25, -28, 0, 5], const Color(0xFFEE7A5E));
    p([25, -28, 30, -10, 0, 5], const Color(0xFFD9654B));
  }

  @override
  bool shouldRepaint(_) => false;
}

/// "Take a break?" — leaving a build keeps every piece built so far.
class BreakSheet extends StatelessWidget {
  const BreakSheet({
    super.key,
    required this.name,
    required this.onKeep,
    required this.onLeave,
  });
  final String name;
  final VoidCallback onKeep, onLeave;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SheetTitle('Take a break?'),
      Text(
        'The ${name.toLowerCase()} keeps every piece you built. Tap it in town to keep going.',
        style: Tk.text(17, weight: FontWeight.w700, height: 1.4),
      ),
      const SizedBox(height: 14),
      TownBtn('Keep building', onTap: onKeep, wide: true),
      const SizedBox(height: 10),
      TownBtn('Back to town', onTap: onLeave, wide: true, kind: BtnKind.white),
    ],
  );
}

/// My goals (the demo's Goals tab): what the town would love next, in
/// words. No counts, no ticks to tally and no level (PAR-03, BAN-07).
class GoalsSheet extends StatelessWidget {
  const GoalsSheet({
    super.key,
    required this.goals,
    required this.onOk,
    this.deeds = const {},
    this.onCard,
  });
  final List<({String icon, String title, String line})> goals;
  final VoidCallback onOk;

  /// The Level road's lit stones.
  final Set<String> deeds;

  /// Opens the mayor card.
  final VoidCallback? onCard;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SheetTitle('My goals', bottom: 12),
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: LevelRoad(deeds: deeds),
      ),
      for (final g in goals)
        Semantics(
          container: true,
          label: '${g.title}. ${g.line}',
          child: ExcludeSemantics(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
              decoration: BoxDecoration(
                color: Fv.creamHi,
                borderRadius: BorderRadius.circular(Fv.rControl),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Fv.pictureWell,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(g.icon, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g.title, style: Tk.text(17, height: 1.25)),
                        const SizedBox(height: 2),
                        Text(
                          g.line,
                          style: Tk.text(
                            15,
                            weight: FontWeight.w700,
                            color: Tk.muted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 6),
      if (onCard != null) ...[
        TownBtn(
          'My mayor card',
          key: const ValueKey('goals-card'),
          kind: BtnKind.white,
          onTap: onCard,
          wide: true,
        ),
        const SizedBox(height: 8),
      ],
      TownBtn('Back to my town', onTap: onOk, wide: true),
    ],
  );
}

/// Town days: how many days the child has visited, and this week's lanterns.
class TownDaysSheet extends StatelessWidget {
  const TownDaysSheet({
    super.key,
    required this.days,
    required this.lit,
    required this.total,
    required this.onOk,
    this.town = 'Sunny Meadow',
  });
  final String town;
  final int days, lit, total;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SheetTitle('Town days'),
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '$days',
            style: Fv.display.copyWith(color: Fv.leaf, fontSize: 52, height: 1),
          ),
          const SizedBox(width: 10),
          Text('${days == 1 ? 'day' : 'days'} in $town', style: Tk.text(18)),
        ],
      ),
      const SizedBox(height: 14),
      // the lanterns sit behind a switch that starts off (handoff 2)
      if (total > 0) ...[
        const SheetHeading('This week’s lanterns'),
        Semantics(
          label: '$lit of $total lanterns lit this week',
          // the lanterns share the row: each up to 62 wide, narrower on a
          // small phone
          child: Row(
            children: [
              for (var i = 0; i < total; i++)
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 62),
                    height: 72,
                    margin: EdgeInsets.only(right: i < total - 1 ? 10 : 0),
                    decoration: BoxDecoration(
                      color: i < lit ? Fv.butterSoft : Fv.creamEdge,
                      borderRadius: BorderRadius.circular(Fv.rKey + 4),
                      border: i < lit
                          ? Border.all(color: Fv.butter, width: 2.5)
                          : null,
                      boxShadow: i < lit
                          ? const [
                              BoxShadow(
                                color: Color(0x73FFD45E),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: i < lit ? 1 : 0.3,
                      child: const FittedBox(
                        child: Text('🏮', style: TextStyle(fontSize: 34)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Each day you visit, a lantern lights up. Light $total and the town has a lantern festival, with 20 seeds for you!',
          style: Tk.text(
            16,
            weight: FontWeight.w700,
            color: Tk.muted,
            height: 1.4,
          ),
        ),
      ],
      const SizedBox(height: 14),
      TownBtn('OK', onTap: onOk, wide: true),
    ],
  );
}

/// Neighbour towns: a gentle leaderboard of stars this week.
class NeighboursSheet extends StatelessWidget {
  const NeighboursSheet({
    super.key,
    required this.rows,
    required this.stars,
    required this.onOk,
    this.offline = false,
  });
  final List<({String name, int stars, bool me})> rows;
  final int stars;

  /// The other towns could not be read yet (no internet).
  final bool offline;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SheetTitle('Neighbour towns', bottom: 8),
      Text(
        'Towns in the valley, building this week. Town stars = builds finished + land explored.',
        style: Tk.text(
          15,
          weight: FontWeight.w700,
          color: Tk.muted,
          height: 1.35,
        ),
      ),
      const SizedBox(height: 12),
      for (final r in rows)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: r.me ? Fv.butterSoft : Fv.creamHi,
            borderRadius: BorderRadius.circular(Fv.rControl),
            border: r.me ? Border.all(color: Fv.butter, width: 2.5) : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${r.me ? '⭐ ' : ''}${r.name}${r.me ? ' (you)' : ''}',
                  style: Tk.text(18),
                ),
              ),
              Text('${r.stars}', style: Tk.text(22, weight: FontWeight.w900)),
            ],
          ),
        ),
      Container(
        margin: const EdgeInsets.only(top: 4, bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Fv.leafSoft,
          borderRadius: BorderRadius.circular(Fv.rControl),
        ),
        child: Text.rich(
          TextSpan(
            style: Tk.text(16, height: 1.35),
            children: [
              const TextSpan(text: '📈 Your town this week: '),
              TextSpan(
                text: '$stars ⭐',
                style: Tk.text(16, weight: FontWeight.w900),
              ),
              const TextSpan(
                text: '. Every finished build and every new land adds a star.',
              ),
            ],
          ),
        ),
      ),
      if (offline)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'The other towns will show when the internet is back.',
            style: Tk.text(16, weight: FontWeight.w700, color: Tk.muted),
          ),
        ),
      Text(
        'A new week starts on Monday.',
        style: Tk.text(16, weight: FontWeight.w700, color: Tk.muted),
      ),
      const SizedBox(height: 14),
      TownBtn('OK', onTap: onOk, wide: true),
    ],
  );
}

/// Night falls: "Today in {town}" (the v5 demo), a few lines with
/// pictures about the day, then what the town would love next. Words
/// only: no counts and no scores.
class SunsetSheet extends StatelessWidget {
  const SunsetSheet({
    super.key,
    required this.built,
    required this.tomorrow,
    required this.onGoodnight,
    this.town = 'Sunny Meadow',
  });
  final String town;
  final List<String> built;
  final String tomorrow;
  final VoidCallback onGoodnight;

  static String _and(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

  /// The day's lines, as shown and read aloud.
  static List<({String pic, String line})> linesFor(
    String town,
    List<String> built,
    String tomorrow,
  ) => [
    if (built.isEmpty)
      (pic: '🏡', line: '$town had a cozy day.')
    else
      (pic: '🏠', line: 'You built ${_and([for (final b in built) _the(b)])}!'),
    (pic: '🌱', line: tomorrow),
  ];

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SheetTitle('Today in $town'),
      for (final l in linesFor(town, built, tomorrow))
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          decoration: BoxDecoration(
            color: Fv.creamHi,
            borderRadius: BorderRadius.circular(Fv.rControl),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Fv.pictureWell,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(l.pic, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l.line, style: Tk.text(17, height: 1.3))),
            ],
          ),
        ),
      const SizedBox(height: 4),
      Text(
        'Time to rest, Mayor. See you tomorrow!',
        textAlign: TextAlign.center,
        style: Tk.text(16, weight: FontWeight.w700, color: Tk.muted),
      ),
      const SizedBox(height: 12),
      TownBtn('🌙 Goodnight', onTap: onGoodnight, wide: true),
    ],
  );
}

/// Today in the town: the grown-ups' report of the session.
class ReportSheet extends StatelessWidget {
  const ReportSheet({
    super.key,
    required this.session,
    required this.content,
    required this.strategies,
    required this.wholeOrPart,
    required this.onDone,
    required this.onLeave,
    this.leaveLabel = 'Leave the town',
    this.town = 'Sunny Meadow',
  });
  final String town;
  final TownSession session;
  final TownContent content;
  final List<String> strategies;
  final List<bool> wholeOrPart;
  final VoidCallback onDone, onLeave;

  /// What the way out is called: with the town as the app's home it leads
  /// to the Family area, not to a Home.
  final String leaveLabel;

  @override
  Widget build(BuildContext context) {
    const how = {
      'clean': 'Right first time',
      'fixed': 'Spotted own mistake and fixed it',
      'taught': 'Worked through together',
    };
    const checkNames = {
      'F11': 'Site check: planks in tens and ones',
      'F13': 'Site check: which cart holds more',
      'F15': 'Site check: next peg',
    };
    const checkHow = {
      'clean': 'Right first time',
      'fixed': 'Spotted own mistake and fixed it',
      'shown': 'Shown by the foreman',
    };
    final log = session.log;
    final own = log.where((e) => e.outcome != 'taught').length;
    final fixed = log.where((e) => e.outcome == 'fixed').length;
    final body = Tk.text(16, weight: FontWeight.w700, height: 1.4);
    final bold = Tk.text(16, weight: FontWeight.w900, height: 1.4);
    TableRow row(List<String> cells, {bool head = false}) => TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Fv.creamLipStrong)),
      ),
      children: [
        for (final c in cells)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            // a heading is one word: it shrinks rather than breaks
            child: head
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      c,
                      maxLines: 1,
                      style: Tk.text(14, weight: FontWeight.w900, height: 1.25),
                    ),
                  )
                : Text(
                    c,
                    style: Tk.text(14, weight: FontWeight.w700, height: 1.25),
                  ),
          ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle('Today in $town'),
        Text.rich(
          TextSpan(
            style: body,
            children: [
              const TextSpan(text: 'Today’s skill: '),
              TextSpan(
                text: 'adding two lengths to find the whole',
                style: bold,
              ),
              const TextSpan(text: ', using a bar picture drawn to scale.'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // plain words, no totals out of a maximum (J7 6.11)
        Text(
          own == log.length
              ? 'Worked out every piece on their own.'
              : own > 0
              ? 'Worked out some pieces on their own, and had help with others.'
              : 'Had help with the pieces today, which is how new skills start.',
          style: body,
        ),
        if (fixed > 0) ...[
          const SizedBox(height: 6),
          Text(
            'Spotted their own mistake and fixed it (a good sign of growth).',
            style: body,
          ),
        ],
        const SizedBox(height: 6),
        Table(
          columnWidths: const {
            0: FlexColumnWidth(2.2),
            1: FlexColumnWidth(2.4),
          },
          children: [
            row(const ['Piece', 'How it went'], head: true),
            for (final n in log)
              row([content.pieceLabel(n.id), how[n.outcome ?? 'taught']!]),
            for (final c in session.checks)
              row([checkNames[c.format] ?? 'Site check', checkHow[c.outcome]!]),
          ],
        ),
        const SizedBox(height: 18),
        if (strategies.isNotEmpty) ...[
          Text.rich(
            TextSpan(
              style: body,
              children: [
                const TextSpan(text: 'When asked how they got it, they said: '),
                TextSpan(
                  text: strategies
                      .map(
                        (e) => const {
                          'hopped': 'hopped on',
                          'bond': 'used the number bond',
                          'knew': 'just knew it',
                          'counted': 'counted',
                        }[e],
                      )
                      .join(', '),
                  style: bold,
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (wholeOrPart.isNotEmpty) ...[
          Text(
            'Spotting which part is the whole: ${wholeOrPart.every((e) => e) ? 'got it right away' : 'still learning (the number bond helps)'}.',
            style: body,
          ),
          const SizedBox(height: 10),
        ],
        TownBtn('Done', onTap: onDone, wide: true),
        const SizedBox(height: 10),
        TownBtn(leaveLabel, onTap: onLeave, wide: true, kind: BtnKind.white),
      ],
    );
  }
}

/// What the child picked in the build menu.
class MenuPick {
  const MenuPick(
    this.item,
    this.tab, {
    this.from,
    this.drag = false,
    this.learn = false,
  });
  final CatalogItem item;
  final String tab;
  final Offset? from;
  final bool drag, learn;
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.fg, this.bg);
  final String text;
  final Color fg, bg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: Fv.small.copyWith(color: fg, fontWeight: FontWeight.w800),
    ),
  );
}

/// "What shall we build?" — the catalogue, in four tabs. Tap a card to
/// learn about it; drag one up onto the town to place it.
class BuildMenuSheet extends StatefulWidget {
  const BuildMenuSheet({
    super.key,
    required this.flow,
    required this.tab,
    required this.onPick,
    this.onRoad,
  });
  final TownFlow flow;
  final String tab;
  final void Function(MenuPick?) onPick;

  /// 🛤️ Draw a road: free, and always there.
  final VoidCallback? onRoad;

  @override
  State<BuildMenuSheet> createState() => _BuildMenuSheetState();
}

class _BuildMenuSheetState extends State<BuildMenuSheet> {
  late String _tab = widget.tab;

  Widget _chip(CatalogItem e) {
    final s = widget.flow.state;
    if (s.built.contains(e.id)) {
      return const _Chip('✓ Built', Fv.leafLip, Fv.leafSoft);
    }
    if (s.onMap.contains(e.id)) {
      return const _Chip('On the map', Fv.ink2, Fv.creamEdge);
    }
    if (e.region == 'any' || s.explored.contains(e.region)) {
      return _Chip('${e.pieces.length} pieces', Fv.ink, Fv.butter);
    }
    return _Chip('In ${regionNames[e.region]}', Fv.ink2, Fv.creamEdge);
  }

  @override
  Widget build(BuildContext context) {
    final flow = widget.flow;
    final items = flow.content.catalog.where((e) => e.tab == _tab).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: SheetTitle('What shall we build?', bottom: 0),
            ),
            // the kit's sheet header: the speaker, then the close key
            SpeakKey(
              key: const ValueKey('menu-speak'),
              onTap: () => flow.ui.say(
                'What shall we build? Tap one to learn about it.',
                asked: true,
              ),
              size: 48,
            ),
            const SizedBox(width: 8),
            CloseKey(onTap: () => widget.onPick(null)),
          ],
        ),
        if (widget.onRoad != null) ...[
          const SizedBox(height: 12),
          TownBtn(
            '🛤️ Draw a road',
            key: const ValueKey('menu-road'),
            kind: BtnKind.white,
            wide: true,
            onTap: widget.onRoad,
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            for (final t in catalogTabs)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: t == catalogTabs.last ? 0 : 8,
                  ),
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = t.id),
                    child: Container(
                      height: 48,
                      margin: const EdgeInsets.only(bottom: 3),
                      decoration: BoxDecoration(
                        gradient: t.id == _tab ? Fv.butterFace : Fv.cardFace,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: t.id == _tab
                                ? Fv.butterLip
                                : Fv.creamLipStrong,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '${t.icon} ${t.label}',
                            style: Tk.text(16, color: Fv.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          'Tap to learn more. Drag one onto your town to place it.',
          style: Tk.text(15, weight: FontWeight.w700, color: Tk.muted),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            final w = (box.maxWidth - 12) / 2;
            // another tab's builds cross-fade in, never a hard swap
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (cur, prev) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  for (final p in prev) IgnorePointer(child: p),
                  ?cur,
                ],
              ),
              child: Wrap(
                key: ValueKey(_tab),
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final e in items)
                    SizedBox(
                      width: w,
                      child: _MenuCard(
                        item: e,
                        asset: flow.game.sprites.assetPath('cat-${e.art}'),
                        live: flow.canPlace(e),
                        chip: _chip(e),
                        onLearn: () =>
                            widget.onPick(MenuPick(e, _tab, learn: true)),
                        onDrag: (at) => widget.onPick(
                          MenuPick(e, _tab, from: at, drag: true),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MenuCard extends StatefulWidget {
  const _MenuCard({
    required this.item,
    required this.asset,
    required this.live,
    required this.chip,
    required this.onLearn,
    required this.onDrag,
  });
  final CatalogItem item;
  final String asset;
  final bool live;
  final Widget chip;
  final VoidCallback onLearn;
  final void Function(Offset) onDrag;

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  Offset? _from;
  bool _dragged = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label:
        '${widget.item.name}. ${widget.live ? 'Tap to learn more, or drag to place it.' : 'Tap to learn more.'}',
    child: Listener(
      onPointerDown: (e) {
        _from = e.position;
        _dragged = false;
      },
      onPointerMove: (e) {
        final f = _from;
        if (f == null || _dragged || !widget.live) return;
        final up = f.dy - e.position.dy;
        if (up > 28 || ((e.position.dx - f.dx).abs() > 40 && up > 12)) {
          _dragged = true;
          widget.onDrag(e.position);
        }
      },
      child: Pressable(
        onTap: () {
          if (!_dragged) widget.onLearn();
        },
        travel: 3,
        builder: (context, down) => Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          decoration: BoxDecoration(
            gradient: down ? Fv.butterFace : Fv.cardFace,
            borderRadius: BorderRadius.circular(Fv.rControl),
            boxShadow: [
              BoxShadow(
                color: down ? Fv.butterLip : Fv.creamLipStrong,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Opacity(
                opacity: widget.live ? 1 : 0.55,
                child: Image.asset(
                  widget.asset,
                  height: 112,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.item.name,
                textAlign: TextAlign.center,
                style: Tk.text(17, weight: FontWeight.w900, height: 1.15),
              ),
              const SizedBox(height: 6),
              widget.chip,
            ],
          ),
        ),
      ),
    ),
  );
}

/// One build, up close: what it is, what you'll work out, what it earns.
class LearnSheet extends StatelessWidget {
  const LearnSheet({
    super.key,
    required this.item,
    required this.flow,
    required this.onBack,
    required this.onPlace,
  });
  final CatalogItem item;
  final TownFlow flow;
  final VoidCallback onBack, onPlace;

  @override
  Widget build(BuildContext context) {
    final e = item;
    final s = flow.state;
    final can = flow.canPlace(e);
    final small = MediaQuery.sizeOf(context).height < 700;
    // a little phone: the pieces go on one line, so Place it stays on
    // the screen (a child won't think to scroll for it)
    // (bigger text from the phone's settings counts as a smaller screen)
    final tiny =
        MediaQuery.sizeOf(context).height /
            MediaQuery.textScalerOf(context).scale(1) <
        620;
    final line = '${e.name}. ${e.about} ${e.why}';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: tiny ? 96 : (small ? 132 : 190),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Fv.creamHi, Fv.pictureWell],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: FractionallySizedBox(
            widthFactor: 0.86,
            child: Image.asset(
              flow.game.sprites.assetPath('cat-${e.art}'),
              height: tiny ? 86 : (small ? 120 : 176),
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: SheetTitle(e.name, bottom: 0)),
            SpeakKey(onTap: () => flow.ui.say(line, asked: true)),
          ],
        ),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            style: Tk.text(18, weight: FontWeight.w700, height: 1.4),
            children: [
              TextSpan(text: '${e.about} '),
              TextSpan(
                text: e.why,
                style: Tk.text(18, weight: FontWeight.w900, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const SheetHeading('You’ll work out'),
        if (tiny)
          Text(_list(e.pieces), style: Tk.text(16, height: 1.35))
        else
          for (var i = 0; i < e.pieces.length; i++)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text(
                '${i + 1}.  ${e.pieces[i]}',
                style: Tk.text(17, height: small ? 1.45 : 1.6),
              ),
            ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            Text(
              '🌱 Seeds when it’s finished',
              style: Tk.text(15, color: Tk.muted),
            ),
            Text(
              '📍 ${e.region == 'any' ? 'Fits anywhere in town' : regionNames[e.region]}',
              style: Tk.text(15, color: Tk.muted),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TownBtn(
                'Back',
                onTap: onBack,
                kind: BtnKind.white,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TownBtn(
                s.built.contains(e.id)
                    ? '✓ Built'
                    : s.onMap.contains(e.id)
                    ? 'It’s on the map'
                    : can
                    ? 'Place it'
                    : flow.firstBefore(e.region) == null
                    ? 'Not open yet'
                    : 'Finish the ${flow.firstBefore(e.region)!.toLowerCase()} first',
                onTap: can ? onPlace : () {},
                kind: can ? BtnKind.yellow : BtnKind.grey,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                fontSize: can ? 20 : 17,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "a, b, c and d".
String _list(List<String> xs) => xs.length < 2
    ? xs.join()
    : '${xs.sublist(0, xs.length - 1).join(', ')} and ${xs.last}';

/// "the pond", and "the mayor's house" (not "the the").
String _the(String name) {
  final n = name.toLowerCase();
  return n.startsWith('the ') ? n : 'the $n';
}
