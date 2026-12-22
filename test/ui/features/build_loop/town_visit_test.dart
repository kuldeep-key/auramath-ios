import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'town_harness.dart';

// A grown-up looking at a child's town from the Family area: the town as
// the child left it, to look round, and nothing they do changes it.

/// A stand-in server for `/api/children/c1/town` that counts what is
/// written to it.
class _Server {
  _Server([this.state]);
  Map<String, Object?>? state;
  bool down = false;
  int gets = 0, puts = 0;

  late final client = ApiClient(
    baseUrl: 'http://test',
    bearer: () => 'token',
    client: MockClient((req) async {
      if (down) throw http.ClientException('no internet');
      expect(req.url.path, '/api/children/c1/town');
      if (req.method == 'PUT') {
        puts++;
        state = ((jsonDecode(req.body) as Map)['state'] as Map).cast();
      } else {
        gets++;
      }
      return http.Response(
        jsonEncode({'childId': 'c1', 'state': state, 'neighbours': null}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
}

/// The mayor's house built, a pond finished, a vegetable patch half done.
Map<String, Object?> _town() => {
  'v': 1,
  'savedAt': 500,
  'introSeen': true,
  'seeds': 40,
  'growth': 1.5,
  'house': {'walls': 3, 'roof': 3, 'chimneyTop': 2, 'pieces': 3, 'done': true},
  'placed': [
    {'id': 'B11a', 'i': 15, 'j': 10, 'stage': 3, 'done': true},
    {'id': 'B03', 'i': 6, 'j': 10, 'stage': 2, 'done': false},
  ],
  'builds': [
    {'id': 'B01', 'at': 100},
    {'id': 'B11a', 'at': 200},
  ],
  'explored': ['R0'],
  'visits': ['2026-12-14'],
};

void main() {
  test('looking reads the later copy, and writes and sends nothing', () async {
    final server = _Server({'savedAt': 200, 'seeds': 30});
    final store = MemoryKeyStore();
    final repo = TownRepository(server.client, store, sendAfter: Duration.zero);

    // the server's copy, with nothing kept on this phone
    var got = await repo.look('c1');
    expect((got.state!['seeds'], got.reached), (30, true));
    expect(await store.read('town.c1'), isNull);

    // this phone's copy is the later one (the child played here offline):
    // shown, and still not sent by looking
    await store.write('town.c1', jsonEncode({'savedAt': 300, 'seeds': 50}));
    got = await repo.look('c1');
    expect(got.state!['seeds'], 50);
    await repo.flush();
    expect(server.puts, 0);
    expect(server.state!['seeds'], 30);

    // no internet: this phone's copy, and it says so
    server.down = true;
    got = await repo.look('c1');
    expect((got.state!['seeds'], got.reached), (50, false));

    // a child with no town yet
    final none = TownRepository(_Server().client, MemoryKeyStore());
    expect((await none.look('c1')).state, isNull);
  });

  testWidgets('a grown-up sees the town as it stands, and cannot change it', (
    tester,
  ) async {
    final server = _Server(_town());
    final store = MemoryKeyStore();
    var left = 0;
    final h = TownHarness(tester, 'visit');
    await h.open(
      repository: TownRepository(
        server.client,
        store,
        sendAfter: Duration.zero,
      ),
      childId: 'c1',
      visitOf: 'Mia',
      onHome: () => left++,
    );
    await h.settle(500, 5);
    await h.shot('town');

    // whose town, and what stands in it, by name
    expect(find.text('Mia’s town'), findsOneWidget);
    expect(find.text('Look only'), findsOneWidget);
    expect(
      find.textContaining('The mayor’s house, Pond', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Still building  Vegetable patch',
        findRichText: true,
      ),
      findsOneWidget,
    );
    // the town itself, as the child left it
    final placed = h.game.town.placed;
    expect(
      [for (final p in placed) (p.id, p.stage, p.done)],
      [('B11a', 3, true), ('B03', 2, false)],
    );

    // none of the child's game: no fox, no menu, no seeds
    expect(find.text('Build'), findsNothing);
    expect(find.text('Neighbours'), findsNothing);
    expect(find.textContaining('Welcome'), findsNothing);
    expect(find.text('40'), findsNothing);

    // a tap names a build, and starts nothing
    final patch = placed.firstWhere((p) => p.id == 'B03');
    await tester.tapAt(h.game.town.placedBounds(patch).center);
    await h.settle(200, 2);
    expect(find.text('Vegetable patch, still being built'), findsOneWidget);
    // and its sign on the map is the hammer alone: no "2/4" for a grown-up
    expect(h.game.town.tagCounts, isFalse);
    expect(find.textContaining('Let’s build'), findsNothing);
    expect(h.flow.ui.building, false);
    await h.shot('named');
    await tester.tapAt(h.game.town.toScreen(h.game.town.plotCenter));
    await h.settle(200, 2);
    expect(find.text('The mayor’s house'), findsOneWidget);

    // looking round is allowed
    final before = h.game.town.scale;
    await tester.tap(find.byIcon(Icons.add_rounded));
    await h.settle(300, 3);
    expect(h.game.town.scale, greaterThan(before));

    // the way back
    await tester.tap(find.byKey(const ValueKey('town-leave')));
    await h.settle(100, 1);
    expect(left, 1);

    // nothing was kept or sent, on leaving or at any point
    await h.close();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    expect(server.puts, 0);
    expect(await store.read('town.c1'), isNull);
    expect(server.state, _town());
  });

  testWidgets('a town not started yet says so', (tester) async {
    final server = _Server();
    final h = TownHarness(tester, 'visit-new');
    await h.open(
      repository: TownRepository(server.client, MemoryKeyStore()),
      childId: 'c1',
      visitOf: 'Mia',
    );
    await h.settle(500, 4);
    expect(find.textContaining('Nothing built yet'), findsOneWidget);
    // the new mayor's welcome is the child's, not shown to someone looking
    expect(find.textContaining('Welcome'), findsNothing);
    await h.shot('new');
    await h.close();
    expect(server.puts, 0);
  });

  testWidgets(
    'with no internet and nothing kept, it says it can’t be reached',
    (tester) async {
      final server = _Server()..down = true;
      final h = TownHarness(tester, 'visit-offline');
      await h.open(
        repository: TownRepository(server.client, MemoryKeyStore()),
        childId: 'c1',
        visitOf: 'Mia',
      );
      await h.settle(500, 4);
      expect(find.textContaining('can’t be reached'), findsOneWidget);
      await h.close();
    },
  );
}
