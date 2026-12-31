import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'package:auramath/ui/features/build_loop/game/gfx.dart';
import 'package:auramath/ui/features/build_loop/game/town_world.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

/// Today's jobs: a bubble over each one's place on the map (doc 6).
void main() {
  test('jobs open by the town’s day: two on day one, more each day', () {
    expect([for (final j in jobsForDay(1)) j.id], ['home', 'post']);
    expect([for (final j in jobsForDay(2)) j.id], contains('bakery'));
    expect(jobsForDay(5), hasLength(townJobs.length));
  });

  test('every round, every band: whole-number answers that fit the story', () {
    for (final band in ['A', 'B', 'C', 'D']) {
      for (final job in townJobs.where((j) => !j.build)) {
        for (var seed = 0; seed < 40; seed++) {
          final qs = jobRound(job, band, math.Random(seed));
          expect(qs, hasLength(job.questions), reason: '${job.id} $band');
          for (final q in qs) {
            expect(q.answer, greaterThanOrEqualTo(0), reason: q.text);
            expect(q.steps, isNotEmpty);
            expect(q.steps.last, contains('${q.answer}'), reason: q.text);
            // a miss never says "Not quite" or "Nearly" (WRG-01)
            for (final l in [q.hint, ...q.steps]) {
              expect(l, isNot(contains('Not quite')));
              expect(l, isNot(contains('Nearly')));
            }
          }
        }
      }
    }
  });

  /// Into town and onto Ollie's post bubble (doc 6: no list, only
  /// bubbles).
  Future<TownHarness> toPost(WidgetTester tester, String name) async {
    final h = TownHarness(tester, name);
    await h.open(startInTown: true);
    await h.settle(500, 3);
    await h.tapPin('post');
    return h;
  }

  testWidgets('no list: no clipboard, at most 4 job bubbles, and the next '
      'one shows when one is done (D-2026-12-24-16)', (tester) async {
    final h = TownHarness(tester, 'jobs-four');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    // the town's day 5: every job is open, more than four
    final today = DateTime.now();
    h.flow.visits.insertAll(0, [
      for (var d = 4; d >= 1; d--)
        DateTime(today.year, today.month, today.day - d),
    ]);
    await h.settle(500, 3);
    expect(h.flow.jobsToday.length, greaterThan(4));
    expect(find.byKey(const ValueKey('town-jobs')), findsNothing);
    expect(find.text('Today’s jobs'), findsNothing);
    final town = h.game.town;
    expect(town.jobPinsVisible, isTrue);
    expect(
      [for (final p in town.jobPins) p.id],
      // the new family's house has no pin (Vishal, 31 Dec)
      ['post', 'bakery', 'market', 'station'],
    );
    await h.shot('four');
    await h.tapPin('post');
    for (var i = 0; i < 2; i++) {
      for (final d in '${h.flow.lastRound![i].answer}'.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(600, 4);
    }
    // the coins the job pays, as a number (D-2026-12-24-11)
    expect(find.text('🪙 +$jobCoins coins'), findsOneWidget);
    expect(find.textContaining('New coins'), findsNothing);
    await h.tap('Tick it off');
    await h.settle(800, 6);
    expect(
      [for (final p in town.jobPins) p.id],
      ['bakery', 'market', 'station', 'lane'],
    );
    await h.close();
  });

  testWidgets('the bakery bubble sits over the head of the person who asks, '
      'not beside them, and stays there as time passes', (tester) async {
    final h = TownHarness(tester, 'jobs-over-person');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    // the town's day 2: the bakery is open
    final today = DateTime.now();
    h.flow.visits.insert(0, DateTime(today.year, today.month, today.day - 1));
    await h.settle(500, 3);
    await h.settle(1000, 6);
    final town = h.game.town;
    final pin = town.jobPins.firstWhere((p) => p.id == 'bakery');
    final who = folk.firstWhere((f) => f.job == 'bakery');
    expect(who.person, isTrue);
    final now = who.at(10);
    final feet = iso(now.wx, now.wy);
    final head = town.sprites.bounds(who.art, feet, 0.5).topCenter;
    expect((pin.at - head).distance, lessThan(4), reason: '${pin.at} $head');
    // the tap the harness makes, over the bubble, still opens the job
    await h.tapPin('bakery');
    expect(h.flow.lastRound, isNotNull);
    await h.close();
  });

  testWidgets('a job round: right answers tick it off and earn coins', (
    tester,
  ) async {
    final h = await toPost(tester, 'jobs-round');
    final before = h.flow.session.seeds;
    await h.shot('round');
    final job = townJobs.firstWhere((j) => j.id == 'post');
    for (var i = 0; i < job.questions; i++) {
      final text = tester
          .widget<Text>(find.byKey(const ValueKey('job-question')))
          .data!;
      // read the answer from the round's own numbers
      final shown = RegExp(
        r'\d+',
      ).allMatches(text).map((m) => int.parse(m[0]!)).toList();
      final step = shown[1] - shown[0];
      final answer = shown.last + step;
      for (final d in '$answer'.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(600, 4);
    }
    expect(find.byKey(const ValueKey('job-thanks')), findsOneWidget);
    expect(find.text('You did them all on your own!'), findsOneWidget);
    await h.shot('end');
    await h.tap('Tick it off');
    await h.settle(500, 4);
    expect(h.flow.jobsDone, contains('post'));
    expect(h.flow.session.seeds, before + 5);
    final day = h.flow.snapshot()['day']! as Map;
    expect(day['jobs'], contains('post'));
    await h.close();
  });

  testWidgets('a miss is quiet and gives a hint; a second, the steps', (
    tester,
  ) async {
    final h = await toPost(tester, 'jobs-miss');
    await tester.tap(find.byKey(const ValueKey('job-key-9')));
    await tester.tap(find.byKey(const ValueKey('job-key-9')));
    await tester.tap(find.byKey(const ValueKey('job-key-9')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('job-check')));
    await h.settle(300, 2);
    expect(find.textContaining('How much does each one go'), findsWidgets);
    expect(find.textContaining('Not quite'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('job-key-9')));
    await tester.tap(find.byKey(const ValueKey('job-key-9')));
    await tester.tap(find.byKey(const ValueKey('job-key-9')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('job-check')));
    await h.settle(300, 2);
    expect(find.textContaining('work it out together'), findsWidgets);
    await h.shot('steps');
    await h.close();
  });

  testWidgets('the steps after a second miss never say the answer; the '
      'child types it (points 7 and 15)', (tester) async {
    final h = await toPost(tester, 'jobs-steps-no-answer');
    final q = h.flow.lastRound!.first;
    Future<void> give(String v) async {
      for (final d in v.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
      }
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(300, 2);
    }

    await give('999');
    await give('999');
    expect(find.textContaining('work it out together'), findsWidgets);
    final answer = RegExp('= ${q.answer}\\b');
    // walk every step: none shows the answer
    for (var k = 0; k < 8; k++) {
      expect(find.textContaining(answer), findsNothing, reason: 'step $k');
      if (find.text('Got it').evaluate().isNotEmpty) break;
      await h.tap('Next');
    }
    await h.tap('Got it');
    // the same question, waiting for the child's own answer
    expect(find.textContaining('Now you type the answer'), findsWidgets);
    expect(find.textContaining('Thank you, Mayor!'), findsNothing);
    await give('${q.answer}');
    expect(find.textContaining('We worked it out together'), findsWidgets);
    await h.close();
  });

  testWidgets('pins over today’s jobs: tap one and it starts; a done job '
      'loses its pin', (tester) async {
    final h = TownHarness(tester, 'jobs-pins');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    final town = h.game.town;
    expect(town.jobPinsVisible, isTrue);
    // the new family's house has no pin on the map (Vishal, 31 Dec)
    expect([for (final p in town.jobPins) p.id], ['post']);
    await h.shot('pins');
    final post = town.jobPins.firstWhere((p) => p.id == 'post');
    final c = town.toScreen(post.at + const Offset(0, -24));
    h.flow.tapMap(c);
    await h.settle(500, 3);
    expect(find.byKey(const ValueKey('job-question')), findsOneWidget);
    expect(town.jobPinsVisible, isFalse);
    for (var i = 0; i < 2; i++) {
      for (final d in '${h.flow.lastRound![i].answer}'.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(600, 4);
    }
    await h.tap('Tick it off');
    await h.settle(800, 6);
    expect(town.jobPins, isEmpty);
    await h.close();
  });

  testWidgets('leaving a round early: the job waits', (tester) async {
    final h = await toPost(tester, 'jobs-leave');
    await tester.tap(find.byKey(const ValueKey('job-back')));
    await h.settle(500, 3);
    expect(find.text('Ollie will wait for you.'), findsOneWidget);
    expect(h.flow.jobsDone, isNot(contains('post')));
    await h.close();
  });
}
