import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'town_harness.dart';

/// The day in two sittings (the v5 demo): halfway, at a quiet moment, the
/// child rests; the sun is kept up, and the day goes on when they're back.
void main() {
  testWidgets('halfway through the day the mayor rests', (tester) async {
    final h = TownHarness(tester, 'rest');
    await h.open(
      startInTown: true,
      dayLength: const Duration(seconds: 2),
      restHalfway: true,
    );
    for (var i = 0; i < 40 && find.text('Rest now').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await h.settle(500, 2);
    }
    expect(
      find.textContaining('Let’s rest and finish the day later'),
      findsOneWidget,
    );
    await h.tap('Rest now');
    await h.settle(500, 3);
    expect(find.text('Rest time, Mayor!'), findsOneWidget);
    expect(find.text('Goodnight, Mayor!'), findsNothing);
    final day = h.flow.snapshot()['day']! as Map;
    expect(day['rested'], isTrue);
    expect(day['night'], isFalse);
    await h.close();
  });

  testWidgets('with one sitting there is no rest', (tester) async {
    final h = TownHarness(tester, 'no-rest');
    await h.open(startInTown: true, dayLength: const Duration(seconds: 2));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await h.settle(500, 2);
    }
    expect(find.text('Rest now'), findsNothing);
    await h.close();
  });

  testWidgets('back the same day after resting: the sun is still up', (
    tester,
  ) async {
    final today = DateTime(2026, 12, 22, 17);
    String ymd(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final h = TownHarness(tester, 'rest-back');
    await h.open(
      startInTown: true,
      now: () => today,
      dayLength: const Duration(minutes: 30),
      restHalfway: true,
    );
    final kept = h.flow.snapshot();
    kept['day'] = {
      'date': ymd(today),
      'playedMs': 16 * 60 * 1000,
      'night': false,
      'rested': true,
      'built': <String>[],
    };
    await h.close();
    final store = MemoryKeyStore();
    await store.write('town.c1', jsonEncode(kept));
    final offline = ApiClient(
      baseUrl: 'http://test',
      bearer: () => 'token',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final again = TownHarness(tester, 'rest-back-2');
    await again.open(
      repository: TownRepository(offline, store, sendAfter: Duration.zero),
      childId: 'c1',
      now: () => today,
      dayLength: const Duration(minutes: 30),
      restHalfway: true,
    );
    await again.settle(500, 4);
    expect(find.textContaining('The sun is still up'), findsOneWidget);
    expect(find.text('Rest time, Mayor!'), findsNothing);
    await again.close();
  });
}
