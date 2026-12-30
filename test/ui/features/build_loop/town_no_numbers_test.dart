import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// What a child sees in the town never counts, ranks or locks (V52-11,
/// STK-02, BAN-05, BAN-07): no day count, no board of other towns, no
/// padlock. The one number is the coins (D-2026-12-24-11).

/// Text with a digit in it, other than the coins on the top bar.
final _digits = find.byWidgetPredicate(
  (w) =>
      w is Text &&
      w.key != const ValueKey('town-coins') &&
      RegExp(r'\d').hasMatch(w.data ?? ''),
);
void main() {
  testWidgets('the town shows no counts, boards, numbers or padlocks', (
    tester,
  ) async {
    final h = TownHarness(tester, 'no-numbers');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    expect(find.text('Town days'), findsNothing);
    expect(find.text('Neighbors'), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    // the coins plate is the coin and how many (D-2026-12-24-11)
    final coins = tester.widget<Text>(find.byKey(const ValueKey('town-coins')));
    expect(coins.data, '${h.flow.session.seeds}');
    expect(h.game.town.tagCounts, isFalse);

    // a build's page says what it gives, not how much
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    expect(find.textContaining(RegExp(r'\d+ seeds')), findsNothing);
    expect(find.textContaining(RegExp(r'\d+ pieces')), findsNothing);
    await h.close();
  });

  testWidgets('Goals lists the town’s goals in words, with no numbers', (
    tester,
  ) async {
    final h = TownHarness(tester, 'goals');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tap('Goals', exact: true);
    expect(find.text('My goals'), findsOneWidget);
    expect(find.text('Give every new family a home'), findsOneWidget);
    expect(find.text('Make friends with everyone in town'), findsOneWidget);
    expect(find.textContaining('Explore '), findsOneWidget);
    expect(_digits, findsNothing);
    await h.tap('Back to my town');
    expect(find.text('My goals'), findsNothing);
    await h.close();
  });

  testWidgets('a tap on Coins says what they are for', (tester) async {
    final h = TownHarness(tester, 'coins');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await tester.tap(find.byKey(const ValueKey('town-coins')));
    await h.settle();
    expect(find.textContaining('These are your coins!'), findsOneWidget);
    // a card with no buttons goes by itself; it never stays for ever
    await h.settle(500, 16);
    expect(h.flow.ui.helper, isNull);
    await h.close();
  });

  testWidgets('a card with no buttons closes with its X', (tester) async {
    final h = TownHarness(tester, 'coins-close');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await tester.tap(find.byKey(const ValueKey('town-coins')));
    await h.settle();
    expect(h.flow.ui.helper, isNotNull);
    await tester.tap(find.byKey(const ValueKey('helper-close')));
    await h.settle(300, 2);
    expect(h.flow.ui.helper, isNull);
    await h.close();
  });

  testWidgets('the voice key turns the reading off and on', (tester) async {
    final h = TownHarness(tester, 'voice');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    expect(h.flow.ui.readAloud, isTrue);
    await tester.tap(find.byKey(const ValueKey('town-voice')));
    await h.settle(300, 2);
    expect(h.flow.ui.readAloud, isFalse);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('town-voice')));
    await h.settle(300, 2);
    expect(h.flow.ui.readAloud, isTrue);
    await h.close();
  });

  testWidgets('left alone on the map, a hand points at Build', (tester) async {
    final h = TownHarness(tester, 'idle');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    double shown() => tester
        .widget<AnimatedOpacity>(find.byKey(const ValueKey('town-point-hand')))
        .opacity;
    expect(shown(), 0);
    await h.settle(1000, 9);
    expect(shown(), 1);
    // a touch puts it away
    await tester.tapAt(const Offset(200, 400));
    await h.settle(300, 2);
    expect(shown(), 0);
    await h.close();
  });
}
