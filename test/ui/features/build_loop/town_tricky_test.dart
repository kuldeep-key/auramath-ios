import 'dart:convert';
import 'dart:math' as math;

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'town_harness.dart';

// The harder question, the "Tricky one" (design docs 3, 4, 6 and 9),
// behind tricky_one: after a building with no miss, a bubble waits over
// it; a tap asks, and one harder question comes a band up.

/// A stand-in for `/api/children/{id}/town` that keeps what is PUT.
class _Server {
  Map<String, Object?>? state;
  late final client = ApiClient(
    baseUrl: 'http://test',
    bearer: () => 'token',
    client: MockClient((req) async {
      if (req.method == 'PUT') {
        state = ((jsonDecode(req.body) as Map)['state'] as Map).cast();
      }
      return http.Response(
        jsonEncode({'childId': 'c1', 'state': state, 'rev': 1}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );

  Map<String, Object?> get day => (state!['day']! as Map).cast();
}

void main() {
  test('tricky_one is its own flag, off unless the server sends it', () {
    expect(const TownSpec().trickyOne, isFalse);
    expect(TownSpec.fromFlags((f) => f == 'tricky_one').trickyOne, isTrue);
    expect(TownSpec.fromFlags((f) => f == 'scrapbook').trickyOne, isFalse);
  });

  /// Builds [name] (on the build menu's [tab]); [miss]: one wrong card on
  /// the first piece, then the right one.
  Future<void> build(
    TownHarness h,
    String tab,
    String name, {
    bool miss = false,
  }) async {
    final tester = h.tester;
    final id = h.flow.content.catalog.firstWhere((e) => e.name == name).id;
    final pieces = h.flow.content.piecesOf(id);
    // the site checks before its pieces are done already: this is about
    // the pieces
    for (final p in pieces) {
      final c = h.flow.content.checkBefore(p.id, h.flow.band);
      if (c != null) h.flow.session.checks.add(SiteCheckLog(c.id, c.format));
    }
    await h.tap('Build', exact: true);
    await h.tap(tab);
    await h.tap(name);
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    for (var k = 0; k < pieces.length; k++) {
      final log = h.flow.session.log.last;
      if (miss && k == 0) {
        await h.answer(log.answer + 1);
        await h.tap('Fix it');
      }
      await h.answer(log.answer);
      await h.settle(700, 6);
    }
    await h.settle(800, 6);
    // the finished card, then a land that opens now
    for (var n = 0; n < 4; n++) {
      final ok = find
          .byWidgetPredicate(
            (w) =>
                w is Text && (w.data == 'Yay!' || w.data == 'Welcome to town!'),
          )
          .hitTestable();
      if (ok.evaluate().isEmpty) break;
      await tester.tap(ok.first);
      await h.settle(600, 6);
    }
  }

  /// A child of 8 in 3rd grade (band C) playing at band B builds the
  /// vegetable patch, with no miss unless [miss].
  Future<TownHarness> buildPatch(
    WidgetTester tester, {
    bool miss = false,
    TownRepository? repository,
    DateTime Function()? now,
    int age = 8,
  }) async {
    final h = TownHarness(tester, 'tricky');
    await h.open(
      startInTown: true,
      childGrade: () async => (age: age, year: 'year_${age - 5}'),
      spec: const TownSpec(trickyOne: true),
      repository: repository,
      childId: repository == null ? null : 'c1',
      now: now,
    );
    await h.settle(500, 3);
    await build(h, 'Farm', 'Vegetable patch', miss: miss);
    return h;
  }

  List<String> pins(TownHarness h) => [
    for (final p in h.game.town.jobPins) p.id,
  ];

  Future<void> tapStar(TownHarness h) async {
    final star = h.game.town.jobPins.firstWhere((p) => p.id == 'tricky');
    await h.tester.tapAt(h.game.town.toScreen(star.at + const Offset(0, -8)));
    await h.settle();
  }

  testWidgets('a building with no miss: a star waits over it, first of '
      'the bubbles, and opens nothing by itself', (tester) async {
    final h = await buildPatch(tester);
    final town = h.game.town;
    expect(town.jobPinsVisible, isTrue);
    expect(pins(h).first, 'tricky');
    expect(pins(h).length, lessThanOrEqualTo(4));
    final star = town.jobPins.first;
    expect(star.icon, '⭐');
    final patch = town.placed.firstWhere((p) => p.id == 'B03');
    expect(star.at, town.over(patch));
    expect(find.textContaining('Want a tricky one?'), findsNothing);
    await h.close();
  });

  testWidgets('a child at their own grade (the app always serves the grade '
      'band): the star shows, and the question is a harder one of the '
      'same band, never above the grade', (tester) async {
    final h = TownHarness(tester, 'tricky-at-grade');
    await h.open(
      startInTown: true,
      band: 'C',
      childGrade: () async => (age: 8, year: 'year_3'),
      spec: const TownSpec(trickyOne: true),
    );
    await h.settle(500, 3);
    await build(h, 'Farm', 'Vegetable patch');
    expect(pins(h).first, 'tricky');
    await tapStar(h);
    await h.tap('Yes, tricky!', exact: true);
    await h.settle(600, 6);
    final u = h.flow.lastServed!;
    final def = h.flow.content.piecesOf('B03').last;
    expect(u.def.id, def.id);
    expect(u.band, 'C');
    // from the half of the band's sets with the bigger numbers
    final r = def.band('C');
    int size(Map<String, int> s) =>
        [...s.values, answerFor(r.family ?? def.family, s)].reduce(math.max);
    final sizes = r.sets.map(size).toList()..sort();
    expect(size(u.slots), greaterThanOrEqualTo(sizes[sizes.length ~/ 2]));
    await h.close();
  });

  testWidgets('a miss in the building: no star; the next with no miss '
      'gets one', (tester) async {
    final h = await buildPatch(tester, miss: true);
    expect(h.game.town.jobPinsVisible, isTrue);
    expect(pins(h), isNot(contains('tricky')));
    await build(h, 'Homes', 'Family cottage');
    expect(pins(h).first, 'tricky');
    final cottage = h.game.town.placed.firstWhere((p) => p.id == 'B02');
    expect(h.game.town.jobPins.first.at, h.game.town.over(cottage));
    await h.close();
  });

  testWidgets('a tap on the star asks; Not now takes the star away', (
    tester,
  ) async {
    final h = await buildPatch(tester);
    await tapStar(h);
    expect(
      find.textContaining('You got them all! Want a tricky one?'),
      findsWidgets,
    );
    expect(find.text('Yes, tricky!'), findsOneWidget);
    await h.tap('Not now', exact: true);
    await h.settle(400, 4);
    expect(pins(h), isNot(contains('tricky')));
    await h.close();
  });

  testWidgets('Yes, tricky!: the last piece a band up, one try, no Help; '
      'right is a line and the Tricky Champ trophy, no coins', (tester) async {
    final h = await buildPatch(tester);
    final seeds = h.flow.session.seeds;
    expect(h.flow.trophies.map((t) => t.name), isNot(contains('Tricky Champ')));
    await tapStar(h);
    await h.tap('Yes, tricky!', exact: true);
    await h.settle(600, 6);
    final u = h.flow.lastServed!;
    expect(u.def.id, h.flow.content.piecesOf('B03').last.id);
    expect(u.band, 'C');
    // one try, and Help does nothing
    expect((h.flow.ui.ctrls as SlotCtrls).onHelp, isNull);
    await h.type(u.answer);
    await tester.tap(find.byKey(const ValueKey('pad-go')));
    await h.settle(300, 3);
    expect(h.flow.ui.helper?.text, 'Wow, you did the tricky one!');
    expect(h.flow.ui.helper?.buttons, isEmpty);
    expect(h.flow.trophies.map((t) => t.name), contains('Tricky Champ'));
    expect(h.flow.session.seeds, seeds);
    expect(pins(h), isNot(contains('tricky')));
    // a line for 2,600 ms, then gone
    await h.settle(500, 6);
    expect(h.flow.ui.helper, isNull);
    await h.close();
  });

  testWidgets('missed: the worked steps, never the answer, nothing lost', (
    tester,
  ) async {
    final h = await buildPatch(tester);
    final seeds = h.flow.session.seeds;
    await tapStar(h);
    await h.tap('Yes, tricky!', exact: true);
    await h.settle(600, 6);
    final u = h.flow.lastServed!;
    await h.answer(u.answer + 1);
    expect(
      find.textContaining('That one was tricky! Let’s look at it together.'),
      findsWidgets,
    );
    final said = RegExp('\\b${u.answer}\\b');
    for (;;) {
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '');
      expect(texts.where(said.hasMatch), isEmpty);
      if (find.text('Next step').evaluate().isEmpty) break;
      await h.tap('Next step', exact: true);
    }
    await h.tap('OK', exact: true);
    await h.settle(400, 4);
    expect(h.flow.ui.building, isFalse);
    expect(h.flow.trophies.map((t) => t.name), isNot(contains('Tricky Champ')));
    expect(h.flow.session.seeds, seeds);
    expect(pins(h), isNot(contains('tricky')));
    await h.close();
  });

  testWidgets('‹ on the tricky question: the town, no Take a break?, and '
      'the star still there', (tester) async {
    final h = await buildPatch(tester);
    await tapStar(h);
    await h.tap('Yes, tricky!', exact: true);
    await h.settle(600, 6);
    final back = find.byKey(const ValueKey('lesson-back'));
    expect(back, findsOneWidget);
    await tester.tap(back);
    await h.settle(500, 6);
    expect(find.textContaining('Take a break?'), findsNothing);
    expect(h.flow.ui.building, isFalse);
    expect(pins(h).first, 'tricky');
    await h.close();
  });

  group('kept with the day', () {
    late _Server server;
    late MemoryKeyStore store;
    TownRepository repo() =>
        TownRepository(server.client, store, sendAfter: Duration.zero);
    final today = DateTime(2026, 12, 14, 10);

    setUp(() {
      server = _Server();
      store = MemoryKeyStore();
    });

    Future<TownHarness> reopen(
      WidgetTester tester,
      DateTime day, {
      Duration dayLength = const Duration(minutes: 30),
      int age = 8,
    }) async {
      final h = TownHarness(tester, 'tricky-kept');
      await h.open(
        repository: repo(),
        childId: 'c1',
        childGrade: () async => (age: age, year: 'year_${age - 5}'),
        spec: const TownSpec(trickyOne: true),
        dayLength: dayLength,
        now: () => day,
      );
      await h.settle(500, 6);
      return h;
    }

    testWidgets('the star is there again when the town opens; goodnight '
        'takes it', (tester) async {
      var h = await buildPatch(tester, repository: repo(), now: () => today);
      expect(server.day['trickyOn'], 'B03');
      expect(server.day['tricky'], 1);
      await h.close();
      h = await reopen(tester, today);
      expect(pins(h).first, 'tricky');
      await h.close();
      h = await reopen(tester, today, dayLength: Duration.zero);
      await h.tap('Goodnight');
      await h.settle();
      expect(find.text('Goodnight, Mayor!'), findsOneWidget);
      expect(server.day['trickyOn'], isNull);
      await h.close();
    });

    Future<void> threeShownOn(
      WidgetTester tester,
      DateTime day, {
      int age = 8,
    }) async {
      final h = await buildPatch(
        tester,
        repository: repo(),
        now: () => day,
        age: age,
      );
      expect(server.day['tricky'], 1);
      await h.close();
      server.state = {
        ...server.state!,
        'savedAt': 1 << 50,
        'day': {...server.day, 'tricky': 3}..remove('trickyOn'),
      };
    }

    testWidgets('3 shown today: no more today', (tester) async {
      await threeShownOn(tester, today);
      final h = await reopen(tester, today);
      await build(h, 'Homes', 'Family cottage');
      expect(h.game.town.jobPinsVisible, isTrue);
      expect(pins(h), isNot(contains('tricky')));
      await h.close();
    });

    testWidgets('3 shown yesterday: a new day starts again', (tester) async {
      // Grade 4: clean answers on two days may move the band up, and
      // one up from there is still not above the grade
      await threeShownOn(tester, today, age: 9);
      final h = await reopen(
        tester,
        today.add(const Duration(days: 1)),
        age: 9,
      );
      await build(h, 'Homes', 'Family cottage');
      expect(pins(h).first, 'tricky');
      expect(server.day['tricky'], 1);
      await h.close();
    });
  });

  test('point 9: below the grade one band up; at it, the same band '
      '(harder) from 2nd grade up, Kindergarten and 5th grade included; '
      'never above the grade', () {
    expect(trickyBand('A', 'B'), 'B');
    expect(trickyBand('B', 'D'), 'C');
    expect(trickyBand('B', 'B'), 'B');
    expect(trickyBand('C', 'C'), 'C');
    expect(trickyBand('D', 'D'), 'D'); // 4th and 5th grade
    expect(trickyBand('A', 'A', kindergarten: true), 'A');
    expect(trickyBand('A', 'A'), isNull); // 1st grade at their grade
  });

  test('the missed steps leave out the answer', () {
    expect(
      trickySteps(['The wall is 9 tiles.', '9 + 3 = 12.', 'It is 12.'], 12),
      ['The wall is 9 tiles.', '9 + 3 = ?.'],
    );
  });
}
