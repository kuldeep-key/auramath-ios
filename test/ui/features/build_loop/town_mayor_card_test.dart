import 'package:auramath/ui/features/build_loop/ui/mayor_card_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The Level road and the mayor card (the demo's goals), with no level
/// number, no "n of m", no ranking, and nothing shown as lost.
void main() {
  test('the title is in words and grows with the deeds', () {
    expect(mayorTitle({}), 'New mayor');
    expect(mayorTitle({'house', 'post'}), 'Busy mayor');
    expect(mayorTitle({'house', 'post', 'garden', 'home'}), 'Builder mayor');
    expect(mayorTitle({for (final d in levelRoad) d.id}), 'Valley mayor');
  });

  testWidgets('goals show the road; the card has the title, the garden and '
      'only the trophies earned', (tester) async {
    final h = TownHarness(tester, 'mayor-card');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    h.flow.state.built.add('B01');
    h.flow.deeds.addAll({'house', 'post'});
    await h.tap('Goals', exact: true);
    await h.settle(500, 3);
    expect(find.byKey(const ValueKey('stone-house')), findsOneWidget);
    expect(find.byKey(const ValueKey('stone-night')), findsOneWidget);
    await h.shot('goals-road');
    await tester.tap(find.byKey(const ValueKey('goals-card')));
    await h.settle(600, 4);
    expect(find.text('Busy mayor'), findsOneWidget);
    expect(find.text('My Learning Garden'), findsOneWidget);
    expect(find.text('First Brick'), findsOneWidget);
    expect(find.text('Land Explorer'), findsNothing);
    expect(find.textContaining(RegExp(r'Level \d|\d+ of \d+')), findsNothing);
    await h.shot('card');
    await h.close();
  });

  testWidgets('the deeds are kept with the town', (tester) async {
    final h = TownHarness(tester, 'mayor-deeds');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    h.flow.deeds.addAll({'house', 'post'});
    expect(h.flow.snapshot()['deeds'], containsAll(['house', 'post']));
    await h.close();
  });
}
