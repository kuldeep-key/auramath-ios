import 'dart:async';
import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'package:auramath/ui/features/build_loop/data/town_skill.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// The demo's first day after the house: the welcome basket, how it felt,
/// Ollie's post and Maria's garden.
void main() {
  test('the basket: all right and quick is up one; two misses down one; '
      'two quick misses are guessing', () {
    const quick = 3000, slow = 15000;
    expect(
      basketStep([for (var i = 0; i < 3; i++) (right: true, ms: quick)]),
      1,
    );
    expect(
      basketStep([
        (right: true, ms: quick),
        (right: true, ms: slow),
        (right: true, ms: quick),
      ]),
      0,
    );
    expect(
      basketStep([
        (right: false, ms: quick),
        (right: false, ms: slow),
        (right: true, ms: quick),
      ]),
      -1,
    );
    expect(
      basketStep([
        (right: false, ms: 900),
        (right: false, ms: 800),
        (right: true, ms: quick),
      ]),
      0,
    );
  });

  test('the nudge: up is a band higher; down is smaller numbers, never a '
      'band below the age', () {
    final up = TownSkills('B')..nudge(1);
    expect({for (final s in up.toJson()) s['band']}, {'C'});
    final down = TownSkills('B')..nudge(-1);
    expect({for (final s in down.toJson()) s['band']}, {'B'});
    expect({for (final s in down.toJson()) s['gentle']}, {gentleFor});
    final top = TownSkills('D')..nudge(1);
    expect(top.any, isFalse);
  });

  test('every band’s basket: three questions with whole answers', () {
    for (final band in ['A', 'B', 'C', 'D']) {
      for (var seed = 0; seed < 20; seed++) {
        final qs = basketRound(band, math.Random(seed));
        expect(qs, hasLength(3));
        for (final q in qs) {
          expect(q.answer, greaterThan(0));
        }
      }
    }
  });

  Future<void> type(WidgetTester tester, int n) async {
    for (final d in '$n'.split('')) {
      await tester.tap(find.byKey(ValueKey('job-key-$d')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('job-check')));
  }

  testWidgets('a wrong answer goes in the basket, never put right; Tough '
      'starts gentler; then the post, the garden, and the town', (
    tester,
  ) async {
    final h = TownHarness(tester, 'first-day');
    await h.open(startInTown: true, firstDay: true);
    await h.settle(500, 3);
    unawaited(h.flow.runFirstDay());
    await h.settle(400, 3);
    expect(
      find.text('We made you a welcome basket, Mayor! Can you fill it?'),
      findsOneWidget,
    );
    await h.tap('Let’s fill it!');
    await h.settle(500, 3);
    expect(find.byKey(const ValueKey('job-back')), findsNothing);
    // the basket's pad: a rub-out key, and Done takes the answer
    expect(find.byKey(const ValueKey('job-key-⌫')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('job-check')),
        matching: find.text('Done'),
      ),
      findsOneWidget,
    );
    final qs = h.flow.lastRound!;
    for (var i = 0; i < 3; i++) {
      // two wrong, slowly: not guessing
      await tester.pump(const Duration(seconds: 3));
      await type(tester, i < 2 ? qs[i].answer + 1 : qs[i].answer);
      await tester.pump(const Duration(milliseconds: 200));
      if (i == 0) {
        expect(find.textContaining('Into the basket!'), findsWidgets);
        expect(find.textContaining('Not quite'), findsNothing);
        await h.shot('basket');
      }
      await h.settle(600, 4);
    }
    expect(find.text('Your basket is full!'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+ of \d+')), findsNothing);
    await h.tap('Thank you!');
    await h.settle(500, 3);
    expect(find.text('How did that feel, Mayor?'), findsOneWidget);
    await h.tap('Tough');
    await h.settle(300, 2);
    await h.tap('OK!');
    expect(h.flow.placed, -1);

    await h.settle(400, 3);
    await h.tap('Let’s sort it');
    await h.settle(500, 3);
    for (var i = 0; i < 2; i++) {
      await type(tester, h.flow.lastRound![i].answer);
      await h.settle(600, 4);
    }
    await h.tap('Tick it off');
    await h.settle(800, 6);
    expect(h.flow.jobsDone, contains('post'));
    expect(find.textContaining('Maria planted flowers'), findsOneWidget);
    await h.tap('Thank you, Maria!');
    await h.settle(400, 3);
    expect(
      find.text('What a first day, Mayor! Now look around your town.'),
      findsOneWidget,
    );
    await h.tap('Look around my town');
    await h.close();
  });
}
