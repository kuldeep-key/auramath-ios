import 'dart:async';
import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'town_harness.dart';

// D-2026-12-24-06: a typed answer with the right answer's digits swapped
// (14 for 41) hears "Check your sum again" and is not a math mistake: no
// miss, no help, not logged. In a building's pieces, in the worked steps
// and in a job round.

/// [v]'s digits the other way round, or null when that is [v] itself.
int? _swapped(int v) {
  final s = int.parse('$v'.split('').reversed.join());
  return isNearMiss(s, v) ? s : null;
}

Future<TownHarness> _toPatch(
  WidgetTester tester, {
  TownSpec spec = const TownSpec(),
}) async {
  final h = TownHarness(tester, 'swap');
  await h.open(startInTown: true, band: 'D', spec: spec);
  await h.settle(500, 3);
  await h.tap('Build', exact: true);
  await h.tap('Farm');
  await h.tap('Vegetable patch');
  await h.tap('Place it');
  await h.settle();
  await h.tap('Place here');
  await h.tap('Let’s build');
  await h.settle(700, 6);
  return h;
}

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

/// The numbers are random: a fresh town until one has what the test needs
/// ([body] returns false to try again).
Future<void> _until(Future<bool> Function() body, String what) async {
  for (var i = 0; i < 8; i++) {
    if (await body()) return;
  }
  fail('no $what in 8 towns');
}

void main() {
  testWidgets('a building piece: the line, the question stays, nothing '
      'counted; then right first try', (tester) async {
    await _until(() async {
      final h = await _toPatch(tester);
      final log = h.flow.session.log.last;
      final s = _swapped(log.answer);
      if (s == null) {
        await h.close();
        return false;
      }
      await h.answer(s);
      expect(h.flow.ui.coach, nearMissLine);
      expect(find.text(nearMissLine), findsOneWidget);
      expect(log.tries, isEmpty);
      expect(h.flow.ui.helper, isNull); // no "Fix it" / "Show me"
      expect(find.byKey(const ValueKey('pad-go')).hitTestable(), findsOne);
      await h.answer(log.answer);
      expect(log.tries, [log.answer]);
      expect(log.outcome, 'clean');
      await h.close();
      return true;
    }, 'piece with two digits or more');
  });

  testWidgets('the worked steps: the line, and the step is not missed', (
    tester,
  ) async {
    await _until(() async {
      final h = await _toPatch(tester, spec: const TownSpec(helpOrder: true));
      final log = h.flow.session.log.last;
      await h.answer(log.answer + 1);
      await h.tap('Fix it');
      await h.answer(log.answer + 1);
      expect(find.textContaining('Let’s work it out together'), findsWidgets);
      var seen = false;
      while (find.text('Build it').evaluate().isEmpty) {
        final step = h.flow.ui.stepNow!;
        final v = step.answer;
        if (v == null) {
          await h.tap('Next step', exact: true);
          continue;
        }
        final s = _swapped(v);
        if (!seen && s != null) {
          seen = true;
          await h.type(s);
          await h.tap('Check', exact: true);
          expect(h.flow.ui.coach, nearMissLine);
          expect(h.flow.ui.stepNow, same(step));
        }
        await h.type(v);
        await h.tap('Check', exact: true);
      }
      await h.close();
      return seen;
    }, 'step with two digits or more');
  });

  testWidgets('a job round: the line, no hint, and right after it is a '
      'first-try cheer', (tester) async {
    await _until(() async {
      final h = TownHarness(tester, 'swap-job');
      await h.open(
        repository: await _kept(),
        now: () => DateTime(2026, 12, 17, 10),
        buyLand: true,
        // band D's land round is all round hundreds now (500, 1500…),
        // whose digits can't be swapped; band B's are not
        band: 'B',
      );
      await h.settle(500, 4);
      unawaited(h.flow.tapSignOf('R1'));
      await h.settle(500, 3);
      await h.tap('Buy it!');
      await h.settle(500, 3);
      Future<void> type(int v) async {
        for (final d in '$v'.split('')) {
          await tester.tap(find.byKey(ValueKey('job-key-$d')));
          await h.settle(60, 1);
        }
        final check = find.byKey(const ValueKey('job-check'));
        await tester.ensureVisible(check);
        await h.settle(100, 1);
        await tester.tap(check);
        await h.settle(300, 2);
      }

      final qs = h.flow.lastRound!;
      final i = qs.indexWhere((q) => _swapped(q.answer) != null);
      if (i < 0) {
        await h.close();
        return false;
      }
      for (var k = 0; k < i; k++) {
        await type(qs[k].answer);
        await h.settle(600, 4);
      }
      final q = h.flow.lastRound![i];
      await type(_swapped(q.answer)!);
      expect(find.textContaining(nearMissLine), findsOneWidget);
      expect(find.textContaining(q.hint), findsNothing);
      // the number stays to put right: rub it out and type the answer
      for (var k = 0; k < 6; k++) {
        await tester.tap(find.byKey(const ValueKey('job-key-⌫')));
      }
      await type(q.answer);
      expect(find.textContaining('You fixed it yourself!'), findsNothing);
      await h.close();
      return true;
    }, 'question with two digits or more');
  });
}
