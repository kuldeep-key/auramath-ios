import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// QST-12: after "I just knew it", one tap: "Which sum did you do?"
// (behind method_check). Built and walked as a child would, from the start
// of the mayor's house.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the sum cards', () {
    late TownContent content;
    setUpAll(() async => content = await TownContent.load());

    Problem house(String band) {
      final def = content.piecesOf('B01').first;
      return Problem(def, band, def.band(band).firstPlay);
    }

    test('two in bands A–B, three in C–D, one that does not fit', () {
      for (final band in ['A', 'B', 'C', 'D']) {
        final cards = partWholeSums(house(band), math.Random(1))!;
        expect(cards, hasLength(band == 'A' || band == 'B' ? 2 : 3));
        expect(cards.where((c) => !c.fits), hasLength(1), reason: band);
      }
    });

    test('every card that fits is a true sum for the bars', () {
      final e = house('C');
      final a = e.parts[0].value, b = e.parts[1].value;
      for (final c in partWholeSums(e, math.Random(2))!) {
        final fits = c.text == '$a + $b = □' || c.text == '□ − $a = $b';
        expect(c.fits, fits, reason: c.text);
      }
    });
  });

  // Up to the walls' "How did you get it?": the walls answered right first
  // time, then "Just knew it".
  Future<TownHarness> toWhy(WidgetTester tester, TownSpec spec) async {
    final h = TownHarness(tester, 'method');
    await h.open(spec: spec);
    await h.settle(500, 3);
    await h.meet();
    await h.tap('Show me');
    await h.tapPlot();
    await h.tap("Mayor's house");
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    await h.tile(h.flow.session.log.last.answer);
    await h.settle(600, 6);
    expect(find.text('Just knew it'), findsOneWidget, reason: 'the why');
    await h.shot('how-did-you-get-it');
    await h.tap('Just knew it');
    await h.settle(400, 3);
    return h;
  }

  testWidgets('with the flag: "Which sum did you do?"; a sum that does not '
      'fit is shown the one that does', (tester) async {
    final h = await toWhy(tester, const TownSpec(methodCheck: true));
    expect(find.text('Which sum did you do?'), findsWidgets);
    await h.shot('which-sum');
    final wrong = find.textContaining('−');
    expect(wrong, findsOneWidget, reason: 'the sum that does not fit');
    await tester.tap(wrong);
    await h.settle(300, 3);
    expect(find.textContaining('This sum fits the bars'), findsWidgets);
    // the answer no longer counts as right alone
    final add = h.flow.skills.toJson().firstWhere((s) => s['id'] == 'add');
    expect((add['recent']! as List).last, containsPair('clean', false));
    await h.close();
  });

  testWidgets('without the flag: "Just knew it" asks nothing more', (
    tester,
  ) async {
    final h = await toWhy(tester, const TownSpec());
    expect(find.text('Which sum did you do?'), findsNothing);
    await h.shot('no-which-sum');
    // the answer still counts as right alone
    final add = h.flow.skills.toJson().firstWhere((s) => s['id'] == 'add');
    expect((add['recent']! as List).last, containsPair('clean', true));
    await h.close();
  });
}
