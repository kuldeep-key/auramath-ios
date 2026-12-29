import 'dart:async';
import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:flutter/widgets.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'town_harness.dart';

// The town as it opens up: a land after a land, the ordering question at
// the mill, questions that follow the child, and Settings obeyed.

final _now = DateTime(2026, 12, 17, 10);

/// A town kept on this phone with [done] built and [going] part-built.
Future<TownRepository> _kept({
  required List<String> done,
  Map<String, Object?>? going,
  List<Map<String, Object?>> skills = const [],
  int seeds = 0,
}) async {
  final store = MemoryKeyStore();
  await store.write(
    'town.local',
    jsonEncode({
      'v': 1,
      'savedAt': 1,
      'introSeen': true,
      'seeds': seeds,
      'house': {
        'walls': 3,
        'roof': 5,
        'chimneyTop': 6,
        'pieces': 3,
        'done': true,
      },
      'builds': [
        for (final id in done) {'id': id, 'at': 1},
      ],
      'placed': [?going],
      if (skills.isNotEmpty) 'skills': skills,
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

Future<void> _carryOn(TownHarness h) async {
  final p = h.game.town.placed.single;
  h.flow.town.lookAt(p.i, p.j, p.w, p.h, toScale: 1.4, fy: 0.5).ignore();
  await h.settle();
  await h.tester.tapAt(h.game.town.placedBounds(p).center);
  await h.settle();
  await h.tap('Let’s build');
  await h.settle(700, 6);
}

/// These tests cover the site checks, which sit behind a switch that
/// starts off (the design docs leave them out): the switch is on here.
const _checksOn = TownSpec(siteChecks: true);

void main() {
  testWidgets('the last build of a land opens the next one', (tester) async {
    final h = TownHarness(tester, 'land');
    final repo = await _kept(
      done: ['B01', 'B02'],
      going: {'id': 'B03', 'i': 6, 'j': 9, 'stage': 3},
    );
    await h.open(repository: repo, now: () => _now, spec: _checksOn);
    await h.settle(500, 4);
    expect(h.flow.state.explored, {'R0'});
    // the bar is full only when every build stands: two of fourteen
    expect(h.flow.ui.growth, closeTo(2 * 2 / 14, 0.001));
    await _carryOn(h);
    while (!h.flow.state.built.contains('B03')) {
      await h.settle(400, 3);
      await h.answer(h.flow.session.log.last.answer);
      await h.settle(900, 8);
    }
    await h.tap('Yay!');
    await h.settle(700, 5);
    expect(
      find.text(
        'Meadow Fields is open! Now you can build the barn and the orchard.',
      ),
      findsOneWidget,
    );
    await h.shot('open');
    expect(h.flow.state.explored, {'R0', 'R1'});
    expect(h.flow.ui.growth, closeTo(2 * 3 / 14, 0.001));
    expect(h.flow.canPlace(h.flow.content.item('B04')), isTrue);
    expect(h.flow.canPlace(h.flow.content.item('B06')), isFalse);
    expect(h.flow.firstBefore('R2'), 'Barn');
    await h.tap('Yay!');
    await h.close();
  });

  testWidgets('bought land: for sale, coins and Benny’s three questions', (
    tester,
  ) async {
    final h = TownHarness(tester, 'land-buy');
    await h.open(
      spec: _checksOn,
      repository: await _kept(done: ['B01', 'B02', 'B03'], seeds: 30),
      now: () => _now,
      buyLand: true,
    );
    await h.settle(500, 4);
    // its turn has come, but it is not the child's until bought
    expect(h.flow.state.explored, {'R0'});
    expect(h.flow.forSale, {'R1'});
    unawaited(h.flow.tapSignOf('R1'));
    await h.settle(500, 3);
    expect(find.textContaining('Benny has 3 tricky questions'), findsOneWidget);
    // never the price or the coins as a number (BLD-10)
    expect(find.textContaining('25'), findsNothing);
    await h.tap('Buy it!');
    await h.settle(500, 3);
    for (var i = 0; i < 3; i++) {
      final q = h.flow.lastRound![i];
      for (final d in '${q.answer}'.split('')) {
        await tester.tap(find.byKey(ValueKey('job-key-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('job-check')));
      await h.settle(600, 4);
    }
    await h.tap('Tick it off');
    await h.settle(700, 6);
    expect(
      find.textContaining('Meadow Fields is yours, Mayor!'),
      findsOneWidget,
    );
    expect(h.flow.state.explored, {'R0', 'R1'});
    expect(h.flow.session.seeds, 5);
    await h.tap('Hooray!');
    await h.close();
  });

  testWidgets('not enough coins: the land waits, and the fox says why', (
    tester,
  ) async {
    final h = TownHarness(tester, 'land-poor');
    await h.open(
      spec: _checksOn,
      repository: await _kept(done: ['B01', 'B02', 'B03'], seeds: 10),
      now: () => _now,
      buyLand: true,
    );
    await h.settle(500, 4);
    unawaited(h.flow.tapSignOf('R1'));
    await h.settle(500, 3);
    expect(find.textContaining('You need more coins'), findsOneWidget);
    await h.tap('OK');
    expect(h.flow.state.explored, {'R0'});
    await h.close();
  });

  testWidgets('a town from before the lands opened catches up', (tester) async {
    final h = TownHarness(tester, 'land-old');
    await h.open(
      spec: _checksOn,
      repository: await _kept(done: ['B01', 'B02', 'B03', 'B04', 'B05']),
      now: () => _now,
    );
    await h.settle();
    expect(h.flow.state.explored, {'R0', 'R1', 'R2'});
    await h.close();
  });

  testWidgets('the mill: three carts in order, wrong then right', (
    tester,
  ) async {
    final h = TownHarness(tester, 'mill');
    const all = ['B01', 'B02', 'B03', 'B04', 'B05', 'B06'];
    // the piece the ordering comes before
    await h.open(band: 'C', spec: _checksOn);
    final check = h.flow.content.siteChecks.firstWhere(
      (c) => c.id == 'B07-S-C',
    );
    final stage = h.flow.content
        .piecesOf('B07')
        .indexWhere((p) => p.id == check.before);
    await h.close();
    await h.open(
      spec: _checksOn,
      band: 'C',
      repository: await _kept(
        done: all,
        going: {'id': 'B07', 'i': 6, 'j': 9, 'stage': stage},
      ),
      now: () => _now,
    );
    await h.settle(500, 4);
    await _carryOn(h);
    final set = check.firstPlay;
    final right = set.inOrder!;
    Future<void> cart(int n) async {
      final f = find.bySemanticsLabel(RegExp('^The cart with $n bricks'));
      expect(f, findsOneWidget);
      await tester.tap(f);
      await h.settle(250, 2);
    }

    await h.shot('carts');
    await cart(right[1]);
    // tapped again, it gives its place back
    await cart(right[1]);
    await cart(right[1]);
    await cart(right[0]);
    await h.shot('two-placed');
    await cart(right[2]);
    await h.settle(400, 3);
    expect(
      find.textContaining('Look at ${right[1]} and ${right[0]}.'),
      findsOneWidget,
    );
    await h.tap('Fix it');
    await h.settle(400, 3);
    for (final n in right) {
      await cart(n);
    }
    await h.settle(400, 3);
    expect(
      find.text('Yes! ${right.join(', ')}. Smallest to biggest.'),
      findsOneWidget,
    );
    await h.shot('in-order');
    expect(h.flow.session.checks, isEmpty);
    await h.tap('Next');
    await h.settle(500, 4);
    expect(h.flow.session.checks.single.outcome, 'fixed');
    await h.close();
  });

  testWidgets('a save that climbed above where it started, opened offline: '
      'back at the start, its answers kept (point 17)', (tester) async {
    final h = TownHarness(tester, 'band-up');
    final going = {'id': 'B02', 'i': 6, 'j': 9, 'stage': 0};
    await h.open(
      spec: _checksOn,
      repository: await _kept(
        done: ['B01'],
        going: going,
        skills: [
          for (final id in ['add', 'take', 'compare', 'two-step'])
            {
              'id': id,
              'from': 'B',
              'band': 'C',
              'recent': [
                {'clean': false, 'day': '2026-12-16'},
              ],
            },
        ],
      ),
      // the grade can't be read: it starts from what it was last time,
      // and goes no higher
      childGrade: () async => throw StateError('no internet'),
      now: () => _now,
    );
    await h.settle(500, 4);
    expect(h.flow.band, 'B');
    final def = h.flow.content.piecesOf('B02').first;
    expect(h.flow.skills.next(def).band, 'B');
    expect(jsonEncode(h.flow.skills.toJson()), contains('"clean":false'));
    await _carryOn(h);
    final answer = h.flow.session.log.last.answer;
    expect(
      def
          .band('B')
          .sets
          .any((s) => h.flow.ui.stripText.contains('${s.values.first}')),
      isTrue,
    );
    await h.answer(answer);
    await h.settle(500, 4);
    final kept = h.flow.snapshot()['skills']! as List;
    expect(jsonEncode(kept), contains('"clean":true'));
    await h.close();
  });

  testWidgets('Read aloud off: quiet until the child asks', (tester) async {
    final said = <String>[];
    final h = TownHarness(tester, 'quiet');
    Future<void> go(bool on) async {
      said.clear();
      await h.open(
        spec: _checksOn,
        repository: await _kept(
          done: ['B01'],
          going: {'id': 'B02', 'i': 6, 'j': 9, 'stage': 0},
        ),
        now: () => _now,
        helps: (readAloud: on, biggerKeys: true, barPatterns: true),
        said: said.add,
      );
      await h.settle(500, 4);
      await _carryOn(h);
    }

    await go(false);
    await h.shot('big-and-patterned');
    expect(said, isEmpty);
    await tester.tap(
      find.descendant(
        of: find.byType(LessonPanel),
        matching: find.bySemanticsLabel('Read it to me'),
      ),
    );
    await h.settle();
    expect(said, [h.flow.ui.stripText]);
    await h.close();

    await go(true);
    expect(said, contains(h.flow.ui.stripText));
    await h.close();
  });
}
