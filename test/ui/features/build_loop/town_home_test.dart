import 'package:auramath/ui/features/build_loop/ui/town_home_screen.dart';
import 'package:auramath/ui/core/motion/motion.dart' show AuraMotion;
import 'package:auramath/ui/core/theme/farm_valley.dart' show Fv;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The child's Home with the town on (the v5 demo's sky splash and home).
void main() {
  Future<({int go, int grown})> pump(
    WidgetTester tester,
    TownHomeInfo info,
  ) async {
    var go = 0, grown = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TownHomeScreen(
          info: () async => info,
          onGo: () => go++,
          onGrownUps: () => grown++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (go: go, grown: grown);
  }

  testWidgets('a new mayor: the line, and Let’s fly in', (tester) async {
    var went = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TownHomeScreen(
          info: () async => (
            nickname: 'Sam',
            town: null,
            night: false,
            rested: false,
            resting: false,
          ),
          onGo: () => went++,
          onGrownUps: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('A little town that grows when you do math.'),
      findsOneWidget,
    );
    await tester.tap(find.textContaining('Let’s fly in'));
    await tester.pumpAndSettle();
    expect(went, 1);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
  });

  testWidgets('flying down: the mayor goes with the camera, into the town', (
    tester,
  ) async {
    // the flight itself: motion on for this one
    AuraMotion.still = false;
    addTearDown(() => AuraMotion.still = true);
    var went = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TownHomeScreen(
          info: () async => (
            nickname: 'Sam',
            town: 'Acorn Hollow',
            night: false,
            rested: false,
            resting: false,
          ),
          face: (s) => SizedBox(key: const ValueKey('face'), width: s),
          onGo: () => went++,
          onGrownUps: () {},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final face = find.byKey(const ValueKey('face'));
    final y0 = tester.getCenter(face.last).dy;
    await tester.tap(find.textContaining('Fly down to my town'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    // the words have faded, the mayor has not: lower down, and bigger
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(of: face.last, matching: find.byType(Opacity)).first,
          )
          .opacity,
      1,
    );
    expect(tester.getCenter(face.last).dy, greaterThan(y0 + 80));
    await tester.pump(const Duration(milliseconds: 600));
    expect(went, 1);
  });

  testWidgets('coming back: the town missed you', (tester) async {
    await pump(tester, (
      nickname: 'Sam',
      town: 'Honey Vale',
      night: false,
      rested: false,
      resting: false,
    ));
    expect(find.text('Honey Vale missed you, Mayor Sam!'), findsOneWidget);
    expect(find.text('Mayor Sam'), findsOneWidget);
    expect(find.textContaining('Fly down to my town'), findsOneWidget);
  });

  testWidgets('after goodnight: no way in until tomorrow', (tester) async {
    await pump(tester, (
      nickname: null,
      town: 'Honey Vale',
      night: true,
      rested: false,
      resting: false,
    ));
    expect(find.text('Goodnight, Mayor! See you tomorrow.'), findsOneWidget);
    expect(find.textContaining('Fly down'), findsNothing);
    expect(find.textContaining('Keep going'), findsNothing);
    // who's playing: another child may have a turn, with a grown-up
    expect(
      find.text('Your town is resting now. Is it someone else’s turn?'),
      findsOneWidget,
    );
    expect(find.text('Made with Julia’s tutoring approach'), findsOneWidget);
  });

  testWidgets('the grown-ups’ key opens on a tap, or a 3 s hold', (
    tester,
  ) async {
    var grown = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TownHomeScreen(
          info: () async => (
            nickname: null,
            town: 'Honey Vale',
            night: false,
            rested: false,
            resting: false,
          ),
          onGo: () {},
          onGrownUps: () => grown++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final key = find.byKey(const ValueKey('town-home-grown-ups'));
    // a tap opens the way to the passcode (Hard, 30 Dec)
    await tester.tap(key);
    await tester.pumpAndSettle();
    expect(grown, 1);
    // a hold does too, once: its release is not a second tap
    final g = await tester.startGesture(tester.getCenter(key));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 1600));
    await g.up();
    await tester.pumpAndSettle();
    expect(grown, 2);
    expect(Fv.ink, isNotNull);
  });

  test('what the town says about today', () {
    final today = DateTime(2026, 12, 22, 18);
    expect(townHomeInfo(null).town, isNull);
    final i = townHomeInfo({
      'introSeen': true,
      'town': 'T04',
      'day': {'date': '2026-12-22', 'night': true},
    }, now: today);
    expect(i.town, 'Honey Vale');
    expect(i.night, isTrue);
    final own = townHomeInfo({
      'introSeen': true,
      'town': 'own',
      'ownName': 'Pebble Rock',
      'day': {'date': '2026-12-21', 'night': true},
    }, now: today);
    expect(own.town, 'Pebble Rock');
    expect(own.night, isFalse); // yesterday's night is over
    expect(townHomeInfo({'introSeen': true}, now: today).town, 'Sunny Meadow');
  });

  testWidgets('a long mayor name and big text: the top row fits', (
    tester,
  ) async {
    // an Android phone, 29 Dec: "Mayor Harbor Ch…" and Grown-ups overflowed
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(393, 852),
          textScaler: TextScaler.linear(1.3),
        ),
        child: MaterialApp(
          home: TownHomeScreen(
            info: () async => (
              nickname: 'Harbor Chauhan',
              town: 'Sunny Meadow',
              night: false,
              rested: false,
              resting: false,
            ),
            onGo: () {},
            onGrownUps: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final key = tester.getRect(
      find.byKey(const ValueKey('town-home-grown-ups')),
    );
    expect(key.right, lessThanOrEqualTo(393 - 20));
  });
}
