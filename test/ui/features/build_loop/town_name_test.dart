import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/data/town_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'town_harness.dart';

/// The child names their town (the v5 demo): signs, Shuffle, their own.
void main() {
  Future<void> toTheSigns(TownHarness h) async {
    await h.open();
    await h.settle(500, 3);
    await h.tap('Hello!');
    await h.tap('Me?!');
    await h.tap('Let’s do it');
    await h.settle(500, 3);
  }

  Iterable<String> signs() => find
      .byWidgetPredicate((w) => '${w.key}'.contains('town-name-T'))
      .evaluate()
      .map((e) => '${e.widget.key}');

  testWidgets('three signs; Shuffle shows three more; the pick names it', (
    tester,
  ) async {
    final h = TownHarness(tester, 'name-signs');
    await toTheSigns(h);
    expect(find.text('Name your town'), findsOneWidget);
    final first = signs().toSet();
    expect(first, hasLength(3));

    // too soon: no name yet, so the fox says what to do
    await h.tap('That’s it!');
    expect(
      find.text('Pick a name first! Tap one of the signs.'),
      findsOneWidget,
    );
    expect(find.text('Name your town'), findsOneWidget);

    await h.tap('Shuffle');
    final next = signs().toSet();
    expect(next, hasLength(3));
    expect(next.intersection(first), isEmpty);

    final key = find
        .byWidgetPredicate((w) => '${w.key}'.contains('town-name-T'))
        .first;
    final id = RegExp(
      r'T\d\d',
    ).firstMatch('${key.evaluate().first.widget.key}')![0];
    await tester.tap(key);
    await h.settle();
    await h.tap('That’s it!');
    await h.settle(500, 3);
    final name = townNameOf(id)!;
    expect(h.flow.townName, name);
    expect(find.textContaining('Mayor of $name!'), findsOneWidget);
    expect(h.flow.snapshot()['town'], id);
    expect(h.flow.snapshot().containsKey('ownName'), isFalse);
    await h.close();
  });

  testWidgets('a name of their own: tidied, checked, kept on the phone', (
    tester,
  ) async {
    final h = TownHarness(tester, 'name-own');
    await toTheSigns(h);
    await h.tap('Type my own');
    await tester.enterText(find.byKey(const ValueKey('town-name-own')), 'zo');
    await h.settle();
    await h.tap('That’s it!');
    expect(
      find.text('Type a name with at least 3 letters first.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('town-name-own')),
      'pebble  rock 7',
    );
    await h.settle();
    await h.tap('That’s it!');
    await h.settle(500, 3);
    expect(h.flow.townName, 'Pebble Rock');
    expect(find.textContaining('Mayor of Pebble Rock!'), findsOneWidget);
    final s = h.flow.snapshot();
    expect(s['town'], ownTownId);
    expect(s['ownName'], 'Pebble Rock');
    await h.close();
  });

  test('names: tidy and check', () {
    expect(tidyTownName('  maple   HILL!! '), 'Maple Hill');
    expect(townNameProblem('Ab'), isNotNull);
    expect(townNameProblem('Poop Town'), isNotNull);
    expect(townNameProblem('Maple Hill'), isNull);
    final ids = {
      for (final t in [...townNames, ...olderTownNames]) t.id,
    };
    expect(ids, hasLength(36));
    // US spelling (Spec 7)
    expect(townNameOf('T14'), 'Cozy Corner');
    expect(townNameOf('T35'), 'Comet Harbor');
  });

  test('a typed name is never sent, and survives the server’s copy', () async {
    Map<String, Object?>? kept;
    final client = ApiClient(
      baseUrl: 'http://test',
      bearer: () => 'token',
      client: MockClient((req) async {
        if (req.method == 'PUT') {
          kept = ((jsonDecode(req.body) as Map)['state'] as Map).cast();
        }
        return http.Response(
          jsonEncode({'childId': 'c1', 'state': kept, 'rev': 1}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final repo = TownRepository(
      client,
      MemoryKeyStore(),
      sendAfter: Duration.zero,
    );
    await repo.save('c1', {
      'savedAt': 100,
      'town': 'own',
      'ownName': 'Pebble Rock',
    });
    await repo.flush();
    expect(kept, {'savedAt': 100, 'town': 'own'});

    // the server's copy is as late: the phone keeps its own name with it
    final got = await repo.load('c1');
    expect(got.state!['ownName'], 'Pebble Rock');
  });

  test(
    'an older server: the name and the rest are left out, the rest kept',
    () async {
      final sent = <Map<String, Object?>>[];
      final client = ApiClient(
        baseUrl: 'http://test',
        bearer: () => 'token',
        client: MockClient((req) async {
          final state = ((jsonDecode(req.body) as Map)['state'] as Map)
              .cast<String, Object?>();
          sent.add(state);
          final day = state['day'];
          final old =
              state.containsKey('town') ||
              (day is Map && day.containsKey('rested'));
          return old
              ? http.Response(
                  '{"detail":"Extra inputs are not permitted"}',
                  400,
                  headers: {'content-type': 'application/json'},
                )
              : http.Response(
                  jsonEncode({'childId': 'c1', 'state': state, 'rev': 1}),
                  200,
                  headers: {'content-type': 'application/json'},
                );
        }),
      );
      final repo = TownRepository(
        client,
        MemoryKeyStore(),
        sendAfter: Duration.zero,
      );
      await repo.save('c1', {
        'savedAt': 100,
        'town': 'T04',
        'seeds': 5,
        'day': {'date': '2026-12-22', 'playedMs': 10, 'rested': true},
      });
      await repo.flush();
      expect(sent.last['seeds'], 5);
      expect(sent.last.containsKey('town'), isFalse);
      expect((sent.last['day']! as Map).containsKey('rested'), isFalse);
    },
  );

  testWidgets('the mayor\'s look is picked after the welcome, before the '
      'name (the demo)', (tester) async {
    final h = TownHarness(tester, 'name-look');
    final picked = <String>[];
    await h.open(
      onPickLook: () async {
        // the welcome is over, and the town has no name yet
        picked.add('look');
        expect(find.text('Name your town'), findsNothing);
      },
    );
    await h.settle(500, 3);
    await h.tap('Hello!');
    await h.tap('Me?!');
    expect(picked, isEmpty);
    await h.tap('Let’s do it');
    await h.settle(500, 3);
    expect(picked, ['look']);
    expect(find.text('Name your town'), findsOneWidget);
  });
}
