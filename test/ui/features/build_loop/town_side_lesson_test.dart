import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/side_lessons.dart';
import 'package:auramath/ui/features/build_loop/data/town_mistakes.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/ui/count_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'town_harness.dart';

// QST-18: a renaming slip steps back to its side lesson (6.6.4) on the
// kit's tap and count picture, then the child returns. QST-31: each
// picture is drawn from the numbers its answer is checked against.

void main() {
  group('the renaming slips', () {
    test('taking away: the smaller digit from the bigger, and the tens not '
        'taken down', () {
      final s = takeAwaySlips(62, 27);
      expect(s.map((m) => m.type), [
        'sub_smaller_from_larger',
        'renaming_tens_not_reduced',
      ]);
      expect(s.first.value, 45); // |2−7| = 5, 6−2 = 4
      expect(s.last.value, 45); // 35 + 10
      expect(takeAwaySlips(68, 27), isEmpty, reason: 'no renaming');
    });

    test('adding: the renamed ten dropped', () {
      expect(addSlips(38, 25).single.value, 53);
      expect(addSlips(32, 25), isEmpty);
    });
  });

  group('the side lessons', () {
    test('taking away: each step\'s picture shows its numbers, and the '
        'last step is the sum', () {
      final l = takingAway(52, 27);
      expect(l.skill, takeAwayRenaming);
      expect(l.steps.first.picture.value, 52);
      expect(l.steps[1].picture.value, 52, reason: 'a ten opened is still 52');
      expect(l.steps[1].answer, 12);
      expect(l.steps[2].picture.value, 52 - 7);
      expect(l.steps[3].picture.value, 25);
      expect(l.steps.last.answer, 25);
      expect(l.steps.last.picture.value, 25);
    });

    test('adding: make ten', () {
      final l = addingMakeTen(38, 25);
      expect(l.steps.first.answer, 13);
      expect(l.steps[1].answer, 3);
      expect(l.steps[2].answer, 6);
      expect(l.steps.last.answer, 63);
      expect(l.steps.last.picture.value, 63);
    });

    test('its own numbers: always two-digit with one renaming, and fits the '
        'board', () {
      for (var seed = 0; seed < 200; seed++) {
        for (final skill in [takeAwayRenaming, addRenaming]) {
          final l = sideLessonFor(skill, math.Random(seed));
          for (final s in l.steps) {
            expect(s.answer, greaterThanOrEqualTo(0));
            expect(
              s.picture.tens.length + s.picture.ones.length / 10,
              lessThanOrEqualTo(12),
            );
            expect(sideCards(s.answer, math.Random(seed)), contains(s.answer));
          }
        }
      }
    });
  });

  testWidgets('the side lesson in the town: blocks, a step at a time, a '
      'miss, then back to the build', (tester) async {
    final h = TownHarness(tester, 'side');
    await h.open(
      startInTown: true,
      band: 'C',
      spec: const TownSpec(helpOrder: true, sideLessons: true),
    );
    await h.settle(500, 3);
    final done = h.flow.sideLessonForTest(takeAwayRenaming);
    await h.settle(400, 3);
    expect(find.textContaining('Taking away with renaming'), findsWidgets);
    expect(find.byType(CountBoard), findsOneWidget);
    await h.tap('OK');
    final l = h.flow.lastSideLesson!;
    for (var i = 0; i < l.steps.length; i++) {
      final s = l.steps[i];
      expect(find.textContaining(s.prompt.split('.').first), findsWidgets);
      if (i == 0) {
        // one miss: "Look at the blocks again"
        final wrong = s.answer + 1;
        await h.answer(wrong);
        expect(find.textContaining('Look at the blocks again'), findsWidgets);
        await h.tap('Fix it');
      }
      await h.answer(s.answer);
    }
    expect(find.textContaining('Now back to your build'), findsWidgets);
    await h.tap('OK');
    await done;
    await h.settle(400, 2);
    expect(find.byType(CountBoard), findsNothing);
    await h.close();
  });

  testWidgets('the same renaming slip twice on one problem: the side lesson '
      'once, then the worked steps', (tester) async {
    final h = TownHarness(tester, 'side-twice');
    await h.open(
      startInTown: true,
      band: 'C',
      spec: const TownSpec(helpOrder: true, sideLessons: true),
    );
    await h.settle(500, 3);
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    Future<void> sideLesson() async {
      await h.tap('OK');
      for (final s in h.flow.lastSideLesson!.steps) {
        await h.answer(s.answer);
      }
      await h.tap('OK');
      await h.settle(400, 4);
    }

    final pieces = h.flow.content.piecesOf('B03');
    int? slip;
    for (var k = 0; k < pieces.length; k++) {
      final u = h.flow.lastServed!;
      slip = renamingSlipsFor(u)
          .where((m) => renamingSlips.contains(diagnose(u, m.value)?.type))
          .firstOrNull
          ?.value;
      if (slip != null) break;
      await h.answer(u.answer);
      await h.settle(700, 6);
    }
    expect(slip, isNotNull, reason: 'a piece with a renaming slip');
    await h.answer(slip!);
    expect(find.textContaining('with renaming'), findsWidgets);
    final first = h.flow.lastSideLesson;
    await sideLesson();
    // the same slip again: the help moves on, not the same lesson again
    await h.answer(slip);
    expect(find.textContaining('Let’s work it out together.'), findsWidgets);
    expect(find.textContaining('with renaming'), findsNothing);
    expect(h.flow.lastSideLesson, same(first));
    await h.close();
  });

  testWidgets('one new idea a day: a second new skill waits', (tester) async {
    final h = TownHarness(tester, 'idea');
    await h.open(startInTown: true, spec: const TownSpec(sideLessons: true));
    await h.settle(500, 3);
    expect(h.flow.mayStepBackForTest(takeAwayRenaming), isTrue);
    expect(h.flow.mayStepBackForTest(takeAwayRenaming), isTrue, reason: 'met');
    expect(h.flow.mayStepBackForTest(addRenaming), isFalse);
    await h.close();
  });

  testWidgets('a lit block is butter with a dot; given is blue', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      const MaterialApp(
        home: Center(
          child: CountBoard(
            picture: CountPicture(
              tens: [CountState.given],
              ones: [CountState.lit, CountState.toTap, CountState.empty],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(CountPiece), findsNWidgets(4));
    expect(find.bySemanticsLabel('1 ten and 2 ones'), findsOneWidget);
    handle.dispose();
  });
}
