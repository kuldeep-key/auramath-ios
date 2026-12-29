import 'dart:async';
import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/ui/job_pictures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'town_harness.dart';

// QST-07/10/31: with job_pictures, a job round is the farm valley demo's:
// its items, a drawn picture and answer cards instead of the number pad.
// Walked as a child would: buy the land, answer Benny's round by cards.

final _now = DateTime(2026, 12, 17, 10);

Future<TownRepository> _kept() async {
  final store = MemoryKeyStore();
  await store.write(
    'town.local',
    jsonEncode({
      'v': 1,
      'savedAt': 1,
      'introSeen': true,
      'seeds': 30,
      'house': {
        'walls': 3,
        'roof': 5,
        'chimneyTop': 6,
        'pieces': 3,
        'done': true,
      },
      'builds': [
        for (final id in ['B01', 'B02', 'B03']) {'id': id, 'at': 1},
      ],
      'placed': [],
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

Future<TownHarness> _toBenny(WidgetTester tester, TownSpec spec) async {
  final h = TownHarness(tester, 'job-demo');
  await h.open(
    repository: await _kept(),
    now: () => _now,
    buyLand: true,
    spec: spec,
  );
  await h.settle(500, 4);
  unawaited(h.flow.tapSignOf('R1'));
  await h.settle(500, 3);
  await h.tap('Buy it!');
  await h.settle(500, 3);
  return h;
}

Future<void> _type(WidgetTester tester, TownHarness h, int v) async {
  for (final d in '$v'.split('')) {
    await tester.tap(find.byKey(ValueKey('job-key-$d')));
    await h.settle(60, 1);
  }
  final check = find.byKey(const ValueKey('job-check'));
  await tester.ensureVisible(check);
  await h.settle(100, 1);
  await tester.tap(check);
}

void main() {
  testWidgets('with the flag: a picture on every question; a number is '
      'typed on the pad, and only a name, place or order is a card to tap '
      '(handoff 3); right answers finish the round', (tester) async {
    final h = await _toBenny(tester, const TownSpec(jobPictures: true));
    final qs = h.flow.lastRound!;
    expect(qs.every((q) => q.vis != null), isTrue);
    for (var i = 0; i < qs.length; i++) {
      final q = h.flow.lastRound![i];
      expect(find.byType(JobPicture), findsOneWidget);
      await h.shot('q$i');
      if (q.labels != null) {
        expect(find.byKey(const ValueKey('job-key-5')), findsNothing);
        await tester.tap(find.byKey(ValueKey('job-card-${q.answer}')));
      } else {
        // a number answer: the pad, and no cards to pick from
        expect(find.byKey(ValueKey('job-card-${q.answer}')), findsNothing);
        await _type(tester, h, q.answer);
      }
      await h.settle(600, 4);
    }
    await h.tap('Tick it off');
    await h.settle(700, 6);
    expect(h.flow.state.explored, {'R0', 'R1'});
    await h.tap('Hooray!');
    await h.close();
  });

  testWidgets('with the flag: a wrong typed number gets a way to look again', (
    tester,
  ) async {
    final h = await _toBenny(tester, const TownSpec(jobPictures: true));
    final q = h.flow.lastRound!.first;
    expect(q.labels, isNull);
    await _type(tester, h, q.answer + 1);
    await h.settle(300, 2);
    expect(find.textContaining(q.hint), findsWidgets);
    await h.close();
  });

  testWidgets('without the flag: the number pad, as before', (tester) async {
    final h = await _toBenny(tester, const TownSpec());
    expect(h.flow.lastRound!.first.choices, isNull);
    expect(find.byKey(const ValueKey('job-key-5')), findsOneWidget);
    expect(find.byType(JobPicture), findsNothing);
    await h.close();
  });

  test('"Two can be right!": the second right card counts', () {
    const q = JobQuestion(
      text: 't',
      answer: 1,
      hint: 'h',
      steps: ['s'],
      pic: '',
      choices: [0, 1, 2, 3],
      alsoRight: [2],
    );
    expect(
      [for (final v in q.choices!) q.isRight(v)],
      [false, true, true, false],
    );
  });

  testWidgets('the pad takes five digits, so 10,000 fits (design doc 3)', (
    tester,
  ) async {
    final h = await _toBenny(tester, const TownSpec());
    for (final d in '123456'.split('')) {
      await tester.tap(find.byKey(ValueKey('job-key-$d')));
      await h.settle(60, 1);
    }
    expect(find.text('12345'), findsOneWidget);
    await h.close();
  });
}
