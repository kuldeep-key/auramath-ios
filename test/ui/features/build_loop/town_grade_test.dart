import 'dart:async';
import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'town_harness.dart';

// Point 17 (D-2026-12-24-19): the town's numbers come from the child's
// school grade, and no child is ever served above it.

final _now = DateTime(2026, 12, 17, 10);

/// A 2nd grader of 9: the age alone would give band D.
Future<({int? age, String? year})> _secondGrader() async =>
    (age: 9, year: 'year_2');

const _kinds = ['add', 'take', 'compare', 'two-step'];

/// A town kept on this phone, the house and B01 built, B02 to start, and
/// [skills] as kept.
Future<TownRepository> _kept(List<Map<String, Object?>> skills) async {
  final store = MemoryKeyStore();
  await store.write(
    'town.local',
    jsonEncode({
      'v': 1,
      'savedAt': 1,
      'introSeen': true,
      'seeds': 0,
      'house': {
        'walls': 3,
        'roof': 5,
        'chimneyTop': 6,
        'pieces': 3,
        'done': true,
      },
      'builds': [
        {'id': 'B01', 'at': 1},
      ],
      'placed': [
        {'id': 'B02', 'i': 6, 'j': 9, 'stage': 0},
      ],
      'skills': skills,
    }),
  );
  return TownRepository(
    ApiClient(
      baseUrl: 'http://test',
      bearer: () => 'token',
      client: MockClient((_) async => throw StateError('not asked')),
    ),
    store,
  );
}

Set<Object?> _bands(TownHarness h) => {
  for (final s in h.flow.skills.toJson()) s['band'],
};

void main() {
  test('1st to 4th grade are bands A to D; Kindergarten, 5th grade and '
      'none are left to the age', () {
    expect(gradeBand('year_1'), 'A');
    expect(gradeBand('year_2'), 'B');
    expect(gradeBand('year_3'), 'C');
    expect(gradeBand('year_4'), 'D');
    expect(gradeBand('Year 2'), 'B', reason: 'as an older child was saved');
    expect(gradeBand('kindergarten'), isNull);
    expect(gradeBand('year_5'), isNull);
    expect(gradeBand(null), isNull);
  });

  testWidgets('a 2nd grader who aces everything stays in band B', (
    tester,
  ) async {
    final h = TownHarness(tester, 'grade-cap');
    await h.open(
      repository: await _kept([
        // four right first time yesterday: one more today moved a band up
        for (final id in _kinds)
          {
            'id': id,
            'from': 'B',
            'band': 'B',
            'recent': [
              for (var i = 0; i < 4; i++) {'clean': true, 'day': '2026-12-16'},
            ],
          },
      ]),
      childGrade: _secondGrader,
      now: () => _now,
    );
    await h.settle(500, 4);
    expect(h.flow.band, 'B', reason: 'the grade, not the age of 9');
    final p = h.game.town.placed.single;
    h.flow.town.lookAt(p.i, p.j, p.w, p.h, toScale: 1.4, fy: 0.5).ignore();
    await h.settle();
    await h.tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    await h.tap('Let’s build');
    await h.settle(700, 6);
    await h.answer(h.flow.session.log.last.answer);
    await h.settle(500, 4);
    final def = h.flow.content.piecesOf('B02').first;
    expect(h.flow.skills.next(def).band, 'B');
    expect(_bands(h), {'B'});
    // the answer counted: five right first time over two days
    expect(
      h.flow.skills.toJson().map((s) => s['recent']! as List),
      contains(hasLength(5)),
    );
    await h.close();
  });

  testWidgets('the welcome basket can’t place a 2nd grader in band C', (
    tester,
  ) async {
    final h = TownHarness(tester, 'grade-basket');
    await h.open(
      startInTown: true,
      firstDay: true,
      childGrade: _secondGrader,
    );
    await h.settle(500, 3);
    unawaited(h.flow.runFirstDay());
    await h.settle(400, 3);
    await h.tap('Let’s fill it!');
    await h.settle(500, 3);
    final qs = h.flow.lastRound!;
    for (final q in qs) {
      for (final d in '${q.answer}'.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(600, 4);
    }
    await h.tap('Thank you!');
    await h.settle(500, 3);
    await h.tap('Too easy');
    await h.settle(300, 2);
    await h.tap('OK!');
    // the basket says up, and the child stays at their grade
    expect(h.flow.placed, 1);
    expect(h.flow.skills.any, isFalse);
    final def = h.flow.content.piecesOf('B02').first;
    expect(h.flow.skills.next(def).band, 'B');
    await h.close();
  });

  testWidgets('an old save at band D for a 2nd grader opens at B, its '
      'answers kept', (tester) async {
    final h = TownHarness(tester, 'grade-old-save');
    await h.open(
      repository: await _kept([
        for (final id in _kinds)
          {
            'id': id,
            // from the age of 9 before point 17, or climbed there
            'from': id == 'add' ? 'D' : 'B',
            'band': 'D',
            'recent': [
              {'clean': true, 'day': '2026-12-16'},
              {'clean': false, 'day': '2026-12-16'},
            ],
            'taught': 1,
            'taughtDay': '2026-12-16',
          },
      ]),
      childGrade: _secondGrader,
      now: () => _now,
    );
    await h.settle(500, 4);
    expect(h.flow.band, 'B');
    for (final def in h.flow.content.piecesOf('B02')) {
      expect(h.flow.skills.next(def).band, 'B');
    }
    final kept = h.flow.skills.toJson();
    expect({for (final s in kept) s['id']}, _kinds.toSet());
    expect({for (final s in kept) s['band']}, {'B'});
    for (final s in kept) {
      expect(s['recent'], hasLength(2));
      expect(s['taught'], 1);
    }
    await h.close();
  });
}
