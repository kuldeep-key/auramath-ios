import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// The town on the smallest phone the app runs on and on a tablet: the same
// day, start to finish, with nothing overflowing (an overflow is an error
// in a test) and every button where a finger can reach it.
void main() {
  for (final (name, size, padding) in const [
    ('a small phone', Size(320, 568), EdgeInsets.only(top: 20)),
    (
      'a narrow tall phone',
      Size(360, 780),
      EdgeInsets.only(top: 44, bottom: 20),
    ),
    ('a tablet', Size(820, 1180), EdgeInsets.only(top: 24, bottom: 20)),
    (
      'a tablet on its side',
      Size(1180, 820),
      EdgeInsets.only(top: 24, bottom: 20),
    ),
  ]) {
    testWidgets('the town on $name', (tester) async {
      final h = TownHarness(tester, 'size-${size.width.round()}');
      await h.open(size: size, padding: padding);
      await h.settle(500, 3);
      await h.shot('arrive');
      await h.tap('Hello!');
      await h.tap('Show me');
      await h.tapPlot();
      await h.shot('choose');
      await h.tap('Mayor\'s house');
      await h.settle(500, 3);
      await h.tap('Let’s build');
      await h.settle(600, 5);
      await h.shot('whole-or-part');
      await h.tap('A part');
      await h.settle(800, 5);
      await h.shot('question');
      for (final v in [
        h.game.site.truth.walls,
        h.game.site.truth.roof,
        h.game.site.truth.chimneyTop,
      ]) {
        await h.settle(400, 3);
        await h.tile(v.round());
        await h.settle(500, 3);
        if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
      }
      await h.settle(800, 10);
      await h.shot('welcome-home');
      await h.tap('Yay!');
      await h.tap('OK!');
      await h.shot('free-play');
      // the menu's names stay whole, on one line each
      for (final label in ['Build', 'Town days', 'Neighbours', 'Home']) {
        final box = tester.renderObject<RenderParagraph>(
          find.text(label, findRichText: true).last,
        );
        // one line of 13 px type is about 14 px tall; two are twice that
        expect(box.size.height, lessThan(20), reason: '"$label" on $name');
      }

      // the catalogue, a build's page, placing, and a build's questions
      await h.tap('Build', exact: true);
      await h.shot('menu');
      await h.tap('Farm');
      await h.tap('Vegetable patch');
      await h.shot('learn');
      // on a small phone the page is taller than the screen: it scrolls
      await tester.ensureVisible(find.text('Place it'));
      await tester.pump(const Duration(milliseconds: 300));
      await h.tap('Place it');
      await h.settle();
      await h.shot('placing');
      await h.tap('Place here');
      await h.tap('Let’s build');
      await h.settle(700, 6);
      await h.shot('piece');
      await h.tile(h.flow.session.log.last.answer);
      await h.settle(500, 3);
      // the site check, then the rest
      if (find.text('Site check').evaluate().isNotEmpty) {
        await h.shot('site-check');
        final pair = h.flow.content
            .checkBefore('B03-P2', 'B')!
            .firstPlay
            .options!;
        await h.tile(pair.reduce((a, b) => a > b ? a : b));
        await h.tap('Next');
        await h.settle(500, 4);
      }
      for (var i = 0; i < 3; i++) {
        await h.settle(400, 3);
        await h.tile(h.flow.session.log.last.answer);
      }
      await h.settle(900, 8);
      expect(find.textContaining('is finished!'), findsOneWidget);
      await h.shot('finished');
      await h.tap('Yay!');
      await h.settle(600, 4);

      // the sheets
      await h.tap('Town days', exact: true);
      await h.shot('town-days');
      await h.tap('OK', exact: true);
      await h.tap('Neighbours', exact: true);
      await h.shot('neighbours');
      await h.tap('OK', exact: true);
      await h.shot('town');
      await h.close();
    });
  }
}
