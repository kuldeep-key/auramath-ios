import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// D-2026-12-24-06: every grade types its numbers on the number pad, Grades
// 1 and 2 too; keys at least 1.5 cm wide (about 94 logical px), 2 cm
// where the phone is wide enough; a rub-out key, and the answer goes in
// with the pad's own button.

/// 1 cm in logical pixels (160 a inch).
const _cm = 160 / 2.54;

Future<TownHarness> _toWalls(
  WidgetTester tester,
  String band, {
  Size size = const Size(393, 852),
  EdgeInsets padding = const EdgeInsets.only(top: 50, bottom: 26),
}) async {
  final h = TownHarness(tester, 'pad-$band');
  await h.open(band: band, size: size, padding: padding);
  await h.settle(500, 3);
  await h.meet();
  await h.tap('Show me');
  await h.tapPlot();
  await h.tap('Mayor\'s house');
  await h.settle(500, 3);
  await h.tap('Let’s build');
  await h.settle(600, 5);
  await h.tap('A part');
  await h.settle(800, 5);
  return h;
}

void main() {
  for (final band in ['A', 'B']) {
    testWidgets('Grade ${band == 'A' ? 1 : 2}: the walls are typed on the '
        'pad, no number cards', (tester) async {
      final h = await _toWalls(tester, band);
      final walls = h.game.site.truth.walls.round();
      expect(find.byKey(ValueKey('tile-$walls')), findsNothing);
      expect(find.byKey(const ValueKey('pad-go')).hitTestable(), findsOne);
      await h.type(walls);
      await tester.tap(find.byKey(const ValueKey('pad-go')));
      await h.settle(500, 6);
      expect(h.flow.session.log.first.tries, [walls]);
      expect(h.flow.session.log.first.outcome, 'clean');
      await h.close();
    });
  }

  // the kit's keys are (content − 16) ÷ 3 wide: 2 cm from a 442-wide
  // screen up
  for (final (name, size, padding, wide) in const [
    ('a 375 x 667 phone', Size(375, 667), EdgeInsets.only(top: 20), false),
    (
      'an iPhone 15',
      Size(393, 852),
      EdgeInsets.only(top: 50, bottom: 26),
      false,
    ),
    ('a tablet', Size(820, 1180), EdgeInsets.only(top: 24, bottom: 20), true),
  ]) {
    testWidgets('on $name the keys are at least 1.5 cm wide'
        '${wide ? ', and 2 cm, no wider' : ''}, all on screen', (tester) async {
      final h = await _toWalls(tester, 'A', size: size, padding: padding);
      for (final k in ['pad-1', 'pad-0', 'pad-rub', 'pad-go']) {
        final key = find.byKey(ValueKey(k));
        expect(key.hitTestable(), findsOne, reason: k);
        final r = tester.getRect(key);
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
        if (k == 'pad-go') continue;
        expect(r.width, greaterThanOrEqualTo(1.5 * _cm), reason: k);
        // 2 cm, and never wider (point 5): a tablet's pad stops growing
        if (wide) {
          expect(
            r.width,
            inInclusiveRange(2 * _cm - 0.5, 2 * _cm + 0.5),
            reason: k,
          );
        }
      }
      // 4 rows of 3, gaps 8: the last row lines up with the others
      for (final (top, low) in const [
        ('1', 'help'),
        ('2', '0'),
        ('3', 'rub'),
      ]) {
        final t = tester.getRect(find.byKey(ValueKey('pad-$top')));
        final l = low == 'help'
            ? tester.getRect(find.bySemanticsLabel('Help me').last)
            : tester.getRect(find.byKey(ValueKey('pad-$low')));
        expect(l.left, moreOrLessEquals(t.left, epsilon: 0.5), reason: low);
        expect(l.width, moreOrLessEquals(t.width, epsilon: 0.5), reason: low);
      }
      await h.close();
    });
  }

  testWidgets('an iPhone 15, a vegetable patch: with the hint open after a '
      'miss, the whole pad is still on screen', (tester) async {
    final h = TownHarness(tester, 'pad-hint');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    final log = h.flow.session.log.last;
    await h.answer(log.answer + 1);
    await h.tap('Show me');
    await h.settle(400, 4);
    expect(h.flow.ui.coach, isNotEmpty);
    for (final k in ['pad-go', 'pad-7', 'pad-0', 'pad-rub']) {
      final key = find.byKey(ValueKey(k));
      expect(key.hitTestable(), findsOne, reason: k);
      expect(
        tester.getRect(key).bottom,
        lessThanOrEqualTo(852 - 26),
        reason: k,
      );
    }
    await h.close();
  });
}
