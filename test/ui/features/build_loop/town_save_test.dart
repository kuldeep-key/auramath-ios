import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'town_harness.dart';

/// A stand-in server for `/api/children/{id}/town`: keeps what is PUT,
/// counts the saves, and answers with a valley.
class _Server {
  Map<String, Object?>? state;
  int rev = 0;
  bool down = false;
  final puts = <Map<String, Object?>>[];

  static const valley = {
    'week': '2026-12-14',
    'stars': 0,
    'towns': [
      {'name': 'Pebble Creek', 'stars': 1},
      {'name': 'Clover Bay', 'stars': 2},
      {'name': 'Honey Hollow', 'stars': 4},
    ],
  };

  late final client = ApiClient(
    baseUrl: 'http://test',
    bearer: () => 'token',
    client: MockClient((req) async {
      if (down) throw http.ClientException('no internet');
      expect(req.url.path, '/api/children/c1/town');
      if (req.method == 'PUT') {
        state = ((jsonDecode(req.body) as Map)['state'] as Map).cast();
        puts.add(state!);
        rev++;
      }
      return http.Response(
        jsonEncode({
          'childId': 'c1',
          'state': state,
          'rev': rev,
          'updatedAt': rev == 0 ? null : 1,
          'neighbours': valley,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
}

void main() {
  test(
    'the later copy wins: the server’s, or this phone’s kept offline',
    () async {
      final server = _Server();
      final store = MemoryKeyStore();
      final repo = TownRepository(
        server.client,
        store,
        sendAfter: Duration.zero,
      );

      // a new town
      expect((await repo.load('c1')).state, isNull);

      // saved on this phone at once, and sent
      await repo.save('c1', {'savedAt': 100, 'seeds': 10});
      await repo.flush();
      expect(server.state!['seeds'], 10);

      // another family phone saved later: this phone takes it
      server.state = {'savedAt': 200, 'seeds': 30};
      final got = await repo.load('c1');
      expect(got.state!['seeds'], 30);
      expect(got.valley!.towns.first.name, 'Pebble Creek');

      // no internet: the phone's copy, kept; sent when the internet is back
      server.down = true;
      await repo.save('c1', {'savedAt': 300, 'seeds': 40});
      await repo.flush();
      expect((await repo.load('c1')).state!['seeds'], 40);
      expect(server.state!['seeds'], 30);
      server.down = false;
      expect((await repo.load('c1')).state!['seeds'], 40);
      await repo.flush();
      expect(server.state!['seeds'], 40);
    },
  );

  test('a server from before crops still keeps the rest of the town', () async {
    final sent = <Map<String, Object?>>[];
    final client = ApiClient(
      baseUrl: 'http://test',
      bearer: () => 'token',
      client: MockClient((req) async {
        final state = ((jsonDecode(req.body) as Map)['state'] as Map)
            .cast<String, Object?>();
        sent.add(state);
        final old = (state['placed']! as List).any(
          (p) => (p as Map)['crop'] != null,
        );
        return http.Response(
          jsonEncode(
            old
                ? {
                    'error':
                        'state.placed.0.crop: Extra inputs are not permitted',
                  }
                : {'childId': 'c1', 'state': state, 'rev': 1},
          ),
          old ? 400 : 200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = MemoryKeyStore();
    final repo = TownRepository(client, store, sendAfter: Duration.zero);
    final town = {
      'savedAt': 9,
      'seeds': 15,
      'placed': [
        {
          'id': 'B03',
          'i': 6,
          'j': 9,
          'stage': 4,
          'done': true,
          'crop': 1500,
          'picked': 1,
        },
        {'id': 'B11a', 'i': 8, 'j': 14, 'stage': 3, 'done': true},
      ],
    };
    await repo.save('c1', town);
    await repo.flush();
    // refused with the crop, taken without it: once each, no more
    expect(sent, hasLength(2));
    expect(sent.last['seeds'], 15);
    expect(sent.last['placed'], [
      {'id': 'B03', 'i': 6, 'j': 9, 'stage': 4, 'done': true},
      {'id': 'B11a', 'i': 8, 'j': 14, 'stage': 3, 'done': true},
    ]);
    // this phone still has the crop, and its copy is the later one
    expect(sent.last['savedAt'], 8);
    final here = jsonDecode((await store.read('town.c1'))!) as Map;
    expect(((here['placed'] as List).first as Map)['crop'], 1500);
    expect(here['savedAt'], 9);
  });

  test(
    'a server that knows neither crops nor skills still keeps the rest',
    () async {
      final sent = <Map<String, Object?>>[];
      final client = ApiClient(
        baseUrl: 'http://test',
        bearer: () => 'token',
        client: MockClient((req) async {
          final state = ((jsonDecode(req.body) as Map)['state'] as Map)
              .cast<String, Object?>();
          sent.add(state);
          final old =
              state.containsKey('skills') ||
              (state['placed']! as List).any((p) => (p as Map)['crop'] != null);
          return http.Response(
            jsonEncode(old ? {'error': 'no'} : {'childId': 'c1', 'rev': 1}),
            old ? 400 : 200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final store = MemoryKeyStore();
      final repo = TownRepository(client, store, sendAfter: Duration.zero);
      await repo.save('c1', {
        'savedAt': 9,
        'seeds': 15,
        'skills': [
          {'id': 'add', 'from': 'B', 'band': 'C'},
        ],
        'placed': [
          {'id': 'B03', 'i': 6, 'j': 9, 'crop': 1500, 'picked': 1},
        ],
      });
      await repo.flush();
      expect(sent, hasLength(3));
      expect(sent.last, {
        'savedAt': 7,
        'seeds': 15,
        'placed': [
          {'id': 'B03', 'i': 6, 'j': 9},
        ],
      });
      // this phone's copy has it all, and is the later one
      final here = jsonDecode((await store.read('town.c1'))!) as Map;
      expect(here['skills'], isNotEmpty);
      expect(here['savedAt'], 9);
    },
  );

  testWidgets('the town is there again: a house, a build half done, seeds', (
    tester,
  ) async {
    final server = _Server();
    final store = MemoryKeyStore();
    TownRepository repo() =>
        TownRepository(server.client, store, sendAfter: Duration.zero);

    // first visit: build the house, place a pond and build one piece
    var h = TownHarness(tester, 'save');
    await h.open(repository: repo(), childId: 'c1');
    await h.settle(500, 3);
    await h.tap('Hello!');
    await h.tap('Show me');
    await h.tapPlot();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    for (final v in [
      h.game.site.truth.walls,
      h.game.site.truth.roof,
      h.game.site.truth.chimneyTop,
    ]) {
      await h.settle(400, 3);
      await h.tile(v.round());
      await h.settle(500, 3);
      if (find.text('Skip').evaluate().isNotEmpty) await h.tap('Skip');
    }
    await h.settle(800, 10);
    await h.tap('Yay!');
    await h.tap('OK!');
    await h.tap('Build', exact: true);
    await h.tap('Nature');
    await h.tap('Pond');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    await h.tile(h.flow.session.log.last.answer);
    await h.settle(500, 4);
    final spot = (
      i: h.game.town.placed.single.i,
      j: h.game.town.placed.single.j,
    );
    final house = h.flow.snapshot()['house']! as Map;
    await h.close();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );

    // the server has it: no names, only ids, sizes and counts
    expect(server.state!['seeds'], 10);
    expect((server.state!['house']! as Map)['done'], true);
    expect(server.state!['placed'], [
      {'id': 'B11a', 'i': spot.i, 'j': spot.j, 'stage': 1, 'done': false},
    ]);

    // the app is opened again: straight to the town as it was
    h = TownHarness(tester, 'save2');
    await h.open(repository: repo(), childId: 'c1');
    await h.settle(500, 4);
    expect(find.textContaining('Welcome to Sunny Meadow'), findsNothing);
    expect(find.text('10'), findsOneWidget); // seeds
    expect(find.text('Build'), findsOneWidget); // free play at once
    final p = h.game.town.placed.single;
    expect(
      (p.id, p.i, p.j, p.stage, p.done),
      ('B11a', spot.i, spot.j, 1, false),
    );
    expect(h.flow.snapshot()['house'], house);
    expect(h.flow.starsThisWeek, 1);
    await h.shot('restored');

    // and carries on: the pond's next piece
    await tester.tapAt(h.game.town.placedBounds(p).center);
    await h.settle();
    await h.tap('Let’s build');
    await h.settle(700, 6);
    for (var i = 0; i < 2; i++) {
      await h.settle(400, 3);
      await h.tile(h.flow.session.log.last.answer);
    }
    await h.settle(900, 8);
    expect(find.textContaining('The pond is finished!'), findsOneWidget);
    await h.tap('Yay!');
    expect(h.flow.starsThisWeek, 2);

    // neighbours: the valley as the server has it this week
    await h.tap('Neighbours', exact: true);
    expect(find.text('Clover Bay'), findsOneWidget);
    expect(find.textContaining('Sunny Meadow (you)'), findsOneWidget);
    await h.shot('neighbours');
    await h.tap('OK', exact: true);
    await h.close();
  });

  testWidgets('a build saved where a lane now runs moves to free ground', (
    tester,
  ) async {
    final server = _Server()
      ..state = {
        'v': 1,
        'savedAt': 5,
        'introSeen': true,
        'house': {
          'walls': 3,
          'roof': 3,
          'chimneyTop': 2,
          'pieces': 3,
          'done': true,
        },
        // row 12 is the second lane now
        'placed': [
          {'id': 'B11a', 'i': 9, 'j': 12, 'stage': 1, 'done': false},
        ],
      };
    final h = TownHarness(tester, 'lane');
    await h.open(
      repository: TownRepository(
        server.client,
        MemoryKeyStore(),
        sendAfter: Duration.zero,
      ),
      childId: 'c1',
    );
    await h.settle(500, 4);
    final p = h.game.town.placed.single;
    expect((p.id, p.stage), ('B11a', 1));
    expect((p.i, p.j), isNot((9, 12)));
    // next to where it was, off the lane, and kept there
    expect((p.i - 9).abs() <= 1 && (p.j - 12).abs() <= 1, isTrue);
    expect(p.j > 12 || p.j + p.h <= 12, isTrue);
    final kept = (h.flow.snapshot()['placed']! as List).single as Map;
    expect((kept['i'], kept['j']), (p.i, p.j));
    await h.shot('moved');
    await h.close();
  });

  testWidgets('a build moved off the lane takes nobody else\'s place', (
    tester,
  ) async {
    final server = _Server()
      ..state = {
        'v': 1,
        'savedAt': 5,
        'introSeen': true,
        'house': {
          'walls': 3,
          'roof': 3,
          'chimneyTop': 2,
          'pieces': 3,
          'done': true,
        },
        'placed': [
          // on row 12, the second lane now: it has to move...
          {'id': 'B03', 'i': 9, 'j': 12, 'stage': 4, 'done': true},
          // ...and this one, saved after it, never was in the way
          {'id': 'B11a', 'i': 11, 'j': 14, 'stage': 3, 'done': true},
        ],
      };
    final h = TownHarness(tester, 'lane2');
    await h.open(
      repository: TownRepository(
        server.client,
        MemoryKeyStore(),
        sendAfter: Duration.zero,
      ),
      childId: 'c1',
    );
    await h.settle(500, 4);
    final town = h.game.town;
    final pond = town.placed.firstWhere((p) => p.id == 'B11a');
    final patch = town.placed.firstWhere((p) => p.id == 'B03');
    // the pond stays exactly where the child put it
    expect((pond.i, pond.j), (11, 14));
    // the patch is off the lane, and on nobody
    expect(patch.j > 12 || patch.j + patch.h <= 12, isTrue);
    bool overlap(int a0, int a1, int b0, int b1) => a0 < b1 && b0 < a1;
    expect(
      overlap(patch.i, patch.i + patch.w, pond.i, pond.i + pond.w) &&
          overlap(patch.j, patch.j + patch.h, pond.j, pond.j + pond.h),
      isFalse,
    );
    await h.close();
  });

  testWidgets('a crop is there again as it was left; an older town\'s patch '
      'starts as sprouts', (tester) async {
    Map<String, Object?> town(Map<String, Object?> patch) => {
      'v': 1,
      'savedAt': 5,
      'introSeen': true,
      'house': {
        'walls': 3,
        'roof': 3,
        'chimneyTop': 2,
        'pieces': 3,
        'done': true,
      },
      'placed': [
        {'id': 'B03', 'i': 6, 'j': 8, 'stage': 4, 'done': true, ...patch},
        {'id': 'B11a', 'i': 10, 'j': 14, 'stage': 3, 'done': true},
      ],
    };
    Future<TownHarness> open(String name, Map<String, Object?> patch) async {
      final h = TownHarness(tester, name);
      await h.open(
        repository: TownRepository(
          (_Server()..state = town(patch)).client,
          MemoryKeyStore(),
          sendAfter: Duration.zero,
        ),
        childId: 'c1',
      );
      await h.settle(300, 3);
      return h;
    }

    // in leaf, picked twice before
    var h = await open('crop', {'crop': 1500, 'picked': 2});
    var patch = h.game.town.placed.firstWhere((p) => p.id == 'B03');
    expect(patch.crop, closeTo(1.5, 0.05));
    expect((patch.picked, patch.ready), (2, false));
    // a build with no crop has none
    expect(h.game.town.placed.firstWhere((p) => p.id == 'B11a').crop, isNull);
    final kept = (h.flow.snapshot()['placed']! as List).cast<Map>();
    expect(kept.first['picked'], 2);
    expect(kept.last.containsKey('crop'), isFalse);
    await h.shot('in-leaf');
    await h.close();

    // ready when it was left: still ready, and says so
    h = await open('crop2', {'crop': 2000, 'picked': 0});
    patch = h.game.town.placed.firstWhere((p) => p.id == 'B03');
    expect(patch.ready, isTrue);
    await h.close();

    // saved by an app from before crops: sprouts, growing from now
    h = await open('crop3', const {});
    patch = h.game.town.placed.firstWhere((p) => p.id == 'B03');
    expect(patch.crop, isNotNull);
    expect(patch.crop, lessThan(0.2));
    expect(patch.picked, 0);
    await h.close();
  });

  testWidgets('a house left part-built waits on its plot', (tester) async {
    final store = MemoryKeyStore();
    final server = _Server()..down = true; // all on the phone, no internet
    TownRepository repo() =>
        TownRepository(server.client, store, sendAfter: Duration.zero);

    var h = TownHarness(tester, 'part');
    await h.open(repository: repo(), childId: 'c1');
    await h.settle(500, 3);
    await h.tap('Hello!');
    await h.tap('Show me');
    await h.tapPlot();
    await h.tap('Mayor\'s house');
    await h.settle(500, 3);
    await h.tap('Let’s build');
    await h.settle(600, 5);
    await h.tap('A part');
    await h.settle(800, 5);
    final walls = h.game.site.truth.walls;
    await h.tile(walls.round());
    await h.settle(600, 5);
    await h.close();

    h = TownHarness(tester, 'part2');
    await h.open(repository: repo(), childId: 'c1');
    await h.settle(500, 4);
    // no hello again; the walls stand; the house waits
    expect(find.textContaining('Welcome to Sunny Meadow'), findsNothing);
    await h.shot('waiting');
    await h.tapPlot();
    expect(
      find.textContaining('Ready to keep building your house?'),
      findsOneWidget,
    );
    await h.tap('Let’s build');
    await h.settle(600, 6);
    expect(find.textContaining('How tall is the roof?'), findsOneWidget);
    expect(h.game.site.built.walls, walls);
    await h.shot('roof-next');
    await h.close();
  });

  testWidgets('a child can leave the town before building anything', (
    tester,
  ) async {
    var left = 0;
    final h = TownHarness(tester, 'leave');
    await h.open(onHome: () => left++);
    await h.settle(500, 3);
    // the fox is talking: the way back is there all the same
    expect(find.textContaining('Welcome to Sunny Meadow'), findsOneWidget);
    await h.shot('way-back');
    await tester.tap(find.byKey(const ValueKey('town-leave')));
    await h.settle(100, 1);
    expect(left, 1);
    await h.close();
  });

  testWidgets('the key back to the house works when the plot is out of view', (
    tester,
  ) async {
    final h = TownHarness(tester, 'home-key');
    await h.open(startInTown: true);
    await h.settle(500, 3);
    final town = h.game.town;
    // drag the map until the mayor's plot is off the screen
    town.panUpdate(const Offset(-900, 0), 1, Offset.zero);
    await h.settle(200, 3);
    expect(town.plotOnScreen, isFalse);
    await tester.tap(find.byKey(const ValueKey('town-home')));
    await h.settle(400, 4);
    expect(town.plotOnScreen, isTrue);
    await h.close();
  });

  testWidgets('night holds for the day; a new day is a new day', (
    tester,
  ) async {
    final store = MemoryKeyStore();
    final server = _Server()..down = true;
    TownRepository repo() =>
        TownRepository(server.client, store, sendAfter: Duration.zero);
    var day = DateTime(2026, 12, 14, 17);

    var h = TownHarness(tester, 'night');
    await h.open(
      repository: repo(),
      childId: 'c1',
      startInTown: true,
      dayLength: Duration.zero,
      now: () => day,
    );
    await h.settle(500, 3);
    await h.tap('Goodnight');
    await h.settle();
    expect(find.text('Goodnight, Mayor!'), findsOneWidget);
    await h.close();

    // later the same day: still night
    h = TownHarness(tester, 'night2');
    await h.open(
      repository: repo(),
      childId: 'c1',
      dayLength: const Duration(minutes: 30),
      now: () => day,
    );
    await h.settle(500, 3);
    expect(find.text('Goodnight, Mayor!'), findsOneWidget);
    await h.close();

    // tomorrow: the town is awake, and it is day two
    day = DateTime(2026, 12, 15, 9);
    h = TownHarness(tester, 'night3');
    await h.open(
      repository: repo(),
      childId: 'c1',
      dayLength: const Duration(minutes: 30),
      now: () => day,
    );
    await h.settle(500, 3);
    expect(find.text('Goodnight, Mayor!'), findsNothing);
    expect(find.text('Build'), findsOneWidget);
    await h.tap('Town days', exact: true);
    expect(find.text('2'), findsOneWidget);
    expect(find.textContaining('days in Sunny Meadow'), findsOneWidget);
    await h.tap('OK', exact: true);
    // with no internet ever, only our own town shows
    await h.tap('Neighbours', exact: true);
    expect(find.textContaining('when the internet is back'), findsOneWidget);
    await h.tap('OK', exact: true);
    await h.close();
  });
}
