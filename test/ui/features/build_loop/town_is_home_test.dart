import 'dart:convert';

import 'package:auramath/app.dart';
import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/routing/paths.dart';
import 'package:auramath/ui/features/build_loop/ui/town_home_screen.dart';
import 'package:auramath/ui/features/build_loop/ui/town_overlays.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:auramath/ui/features/child_home/views/home_screen.dart';
import 'package:auramath/ui/features/grown_ups/views/passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../helpers/app_harness.dart';
import 'shot_helper.dart';
import 'town_harness.dart';

/// With `build_loop` on, the town is the child's home: no old Home, no
/// Keep going, no trail. With it off, nothing has changed.
/// A grown-up's phone, handed to the child.
const handedOver = {...parentPhone, 'childId': 'child-1'};

void main() {
  Future<void> boot(
    WidgetTester tester,
    String at, {
    required bool town,
    Map<String, String> stored = pairedChildPhone,
  }) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    rootBundle.clear();
    await tester.runAsync(loadNunito);
    final (deps, server) =
        await tester.runAsync(
          () => testDeps(
            stored: stored,
            flags: {...allScreensOn, 'build_loop': town},
          ),
        ) ??
        (throw StateError('no deps'));
    server.on('GET /api/children', {
      'children': [
        {'id': 'child-1', 'displayName': 'Mira'},
      ],
    });
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(AuraApp(deps: deps, initialLocation: at));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  }

  testWidgets('the town on: Home is the sky over the town, with no Keep '
      'going; its button flies down into the town', (tester) async {
    await boot(tester, Paths.home, town: true);
    expect(find.byType(TownHomeScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('Keep going'), findsNothing);
    expect(find.text('My trail'), findsNothing);
    await tester.tap(find.textContaining('Let’s fly in'));
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(TownScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('the town on: Home’s grown-ups key, held, goes to the '
      'passcode and the Family area', (tester) async {
    await boot(tester, Paths.home, town: true, stored: handedOver);
    final key = find.byKey(const ValueKey('town-home-grown-ups'));
    final g = await tester.startGesture(tester.getCenter(key));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await g.up();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    final pass = tester.widget<PasscodeScreen>(find.byType(PasscodeScreen));
    expect(pass.to, Paths.grownUps);
    await close(tester);
  });

  testWidgets('the town on: the lock goes to the Family area, not by way of '
      'the picker', (tester) async {
    await boot(tester, Paths.buildLoop, town: true, stored: handedOver);
    await tester.tap(find.byKey(const ValueKey('town-family')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    final pass = tester.widget<PasscodeScreen>(find.byType(PasscodeScreen));
    expect(pass.to, Paths.grownUps);
    await close(tester);
  });

  testWidgets('the town on: Welcome back, which offers Keep going, is not '
      'shown', (tester) async {
    await boot(tester, Paths.welcomeBack, town: true);
    expect(find.byType(TownScreen), findsOneWidget);
    expect(find.text('Keep going'), findsNothing);
    await close(tester);
  });

  testWidgets('the town on: the trail is switched off', (tester) async {
    await boot(tester, Paths.trail, town: true);
    expect(find.byType(TownScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('the town off: Home is as it was', (tester) async {
    await boot(tester, Paths.home, town: false);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Keep going'), findsOneWidget);
    expect(find.text('My trail'), findsOneWidget);
    expect(find.byType(TownScreen), findsNothing);
    await close(tester);
  });

  testWidgets('the town as home: a lock for grown-ups, no Home, no Back', (
    tester,
  ) async {
    var left = 0;
    final h = TownHarness(tester, 'home');
    await h.open(startInTown: true, isHome: true, onHome: () => left++);
    await h.settle(500, 6);
    await h.shot('town-is-home');
    // the tab bar: no Home tab
    expect(find.text('Build'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.byKey(const ValueKey('town-leave')), findsNothing);
    // the lock is the grown-ups' way to the Family area
    final lock = find.byKey(const ValueKey('town-family'));
    expect(lock, findsOneWidget);
    await tester.tap(lock);
    await h.settle();
    expect(left, 1);
    await h.close();
  });

  testWidgets('the town as home: the lock is there for a new mayor too', (
    tester,
  ) async {
    final h = TownHarness(tester, 'home-new');
    await h.open(isHome: true);
    await h.settle(500, 6);
    expect(find.byKey(const ValueKey('town-family')), findsOneWidget);
    expect(find.byKey(const ValueKey('town-leave')), findsNothing);
    await h.close();
  });

  testWidgets('the town as home: at night, the Family area and not Home', (
    tester,
  ) async {
    final h = TownHarness(tester, 'home-night');
    await h.open(startInTown: true, dayLength: Duration.zero, isHome: true);
    await h.settle(500, 3);
    await h.tap('Goodnight');
    await h.settle();
    expect(find.text('Goodnight, Mayor!'), findsOneWidget);
    expect(find.textContaining('Family area'), findsOneWidget);
    expect(find.textContaining('Home'), findsNothing);
    // one way for a grown-up, not two
    expect(find.textContaining('Grown-ups'), findsNothing);
    await h.shot('goodnight');
    await h.close();
  });

  testWidgets('a town to visit (not home) keeps its Home tab and Back', (
    tester,
  ) async {
    final h = TownHarness(tester, 'visit');
    await h.open(startInTown: true);
    await h.settle(500, 6);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byKey(const ValueKey('town-family')), findsNothing);
    await h.close();
  });

  testWidgets('the way in: the town’s name shows once, then is gone', (
    tester,
  ) async {
    final h = TownHarness(tester, 'arrive');
    await h.open(
      startInTown: true,
      isHome: true,
      now: () => DateTime(2026, 12, 16, 9),
    );
    // on the way down: high over the valley, the name over the map
    final t = h.game.town;
    expect(t.scale, lessThan(1.12));
    expect(find.byKey(const ValueKey('town-arrival')), findsOneWidget);
    expect(find.text('Good morning, Mayor!'), findsOneWidget);
    await h.shot('arriving');
    await h.settle(500, 8);
    expect(find.byKey(const ValueKey('town-arrival')), findsNothing);
    // chrome changing around it does not bring it back
    await h.tap('Build', exact: true);
    await h.settle();
    expect(find.text('Good morning, Mayor!'), findsNothing);
    await h.close();
  });

  testWidgets('left open overnight: back in the morning it is a new day, '
      'not still night', (tester) async {
    var clock = DateTime(2026, 12, 16, 19);
    final store = MemoryKeyStore();
    final repo = TownRepository(
      ApiClient(
        baseUrl: 'http://test',
        bearer: () => 'token',
        client: MockClient((_) async => throw http.ClientException('off')),
      ),
      store,
    );
    final h = TownHarness(tester, 'dawn');
    await h.open(
      startInTown: true,
      dayLength: Duration.zero,
      isHome: true,
      repository: repo,
      now: () => clock,
    );
    await h.settle(500, 3);
    await h.tap('Goodnight');
    await h.settle();
    expect(find.text('Goodnight, Mayor!'), findsOneWidget);

    // the phone sleeps with the app open, and wakes the next morning
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await h.settle(200, 2);
    final kept =
        (jsonDecode(
                  (await tester.runAsync<String?>(
                    () => store.read('town.local'),
                  ))!,
                )
                as Map)['day']
            as Map;
    expect(kept['date'], '2026-12-16');
    expect(kept['night'], true);
    clock = DateTime(2026, 12, 17, 8);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    // the town opens afresh: the way in again, with the morning's hello
    var hello = false;
    for (var i = 0; i < 40 && !hello; i++) {
      await h.settle(100, 1);
      hello = find.text('Good morning, Mayor!').evaluate().isNotEmpty;
    }
    expect(hello, isTrue);
    expect(find.text('Goodnight, Mayor!'), findsNothing);
    await h.settle(500, 8);
    // yesterday stays yesterday's: what is kept now is not night
    h.flow.save();
    await h.settle(200, 2);
    final today =
        (jsonDecode(
                  (await tester.runAsync<String?>(
                    () => store.read('town.local'),
                  ))!,
                )
                as Map)['day']
            as Map;
    expect(today['date'], '2026-12-17');
    expect(today['night'], false);
    await h.close();
  });

  testWidgets('ACC-03: consent withdrawn stops the town, and agreeing again '
      'starts it', (tester) async {
    var withdrawn = false;
    var kept = 0;
    final repo = TownRepository(
      ApiClient(
        baseUrl: 'http://test',
        bearer: () => 'token',
        client: MockClient((r) async {
          if (r.method == 'PUT') {
            if (withdrawn) return http.Response('{"error":"withdrawn"}', 403);
            kept++;
          }
          return http.Response('{"state":null,"paused":$withdrawn}', 200);
        }),
      ),
      MemoryKeyStore(),
      sendAfter: Duration.zero,
    );
    var left = 0;
    final h = TownHarness(tester, 'paused');
    await h.open(
      startInTown: true,
      isHome: true,
      repository: repo,
      childId: 'c1',
      onHome: () => left++,
    );
    await h.settle(500, 8);
    expect(find.text('Ask your family'), findsNothing);
    expect(kept, greaterThan(0));

    // a grown-up withdraws on another phone: the next save is refused
    withdrawn = true;
    h.flow.save();
    await h.settle(300, 4);
    expect(find.text('Ask your family'), findsOneWidget);
    await h.shot('paused');
    await h.tap('Family area');
    expect(left, 1, reason: 'the only way on is the grown-ups’');

    // agreed again there: back in the app, the town goes on
    withdrawn = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await h.settle(200, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(400, 4);
    expect(find.text('Ask your family'), findsNothing);
    expect(find.text('Build'), findsOneWidget);
    await h.close();
  });

  testWidgets('ACC-03: opened while withdrawn, the town says so at once', (
    tester,
  ) async {
    final repo = TownRepository(
      ApiClient(
        baseUrl: 'http://test',
        bearer: () => 'token',
        client: MockClient(
          (r) async => r.method == 'PUT'
              ? http.Response('{"error":"withdrawn"}', 403)
              : http.Response('{"state":null,"paused":true}', 200),
        ),
      ),
      MemoryKeyStore(),
    );
    final h = TownHarness(tester, 'paused-open');
    await h.open(isHome: true, repository: repo, childId: 'c1');
    await h.settle(300, 3);
    expect(find.text('Ask your family'), findsOneWidget);
    await h.close();
  });

  testWidgets('the same day: coming back to the app changes nothing', (
    tester,
  ) async {
    final h = TownHarness(tester, 'same-day');
    final clock = DateTime(2026, 12, 16, 10);
    await h.open(startInTown: true, isHome: true, now: () => clock);
    await h.settle(500, 8);
    final before = h.flow;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await h.settle(200, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(400, 4);
    expect(identical(h.flow, before), isTrue);
    expect(find.text('Build'), findsOneWidget);
    await h.close();
  });

  test('the hello follows the hour', () {
    expect(Arrival.hello(7), 'Good morning, Mayor!');
    expect(Arrival.hello(13), 'Good afternoon, Mayor!');
    expect(Arrival.hello(19), 'Good evening, Mayor!');
  });

  testWidgets('a town to visit has no arrival title', (tester) async {
    final h = TownHarness(tester, 'visit-title');
    await h.open(startInTown: true);
    expect(find.byKey(const ValueKey('town-arrival')), findsNothing);
    await h.close();
  });

  testWidgets('the way in: the camera comes down to the plot', (tester) async {
    final h = TownHarness(tester, 'glide');
    await h.open(startInTown: true, isHome: true);
    // by now the glide is over: the camera is where it always rested
    await h.settle(500, 6);
    final t = h.game.town;
    final rest = t.scale;
    final at = t.toScreen(t.plotCenter);
    expect(rest, closeTo(1.12, 0.001));
    expect(at.dx, closeTo(393 / 2 + 40 * 1.12, 1));
    expect(at.dy, closeTo(852 * 0.55, 1));
    await h.close();
  });
}
