import 'dart:io';

import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shot_helper.dart';

// Walks the town's first day end to end, tapping what a child would tap:
// arrive, pick the plot, build the mayor's house (one wrong answer on the
// way, fixed), then choose a cottage from the catalogue, place it and
// build it. With TOWN_SHOTS set it also saves a picture of each step.
void main() {
  testWidgets('day one: the mayor builds a house, then a cottage', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(loadNunito);
    final out = Platform.environment['TOWN_SHOTS'];
    final key = GlobalKey();
    final screenKey = GlobalKey<TownScreenState>();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(393, 852),
            padding: EdgeInsets.only(top: 50, bottom: 26),
          ),
          child: RepaintBoundary(
            key: key,
            child: TownScreen(key: screenKey, onHome: () {}),
          ),
        ),
      ),
    );

    // real time for asset decoding, then a frame
    Future<void> settle([int ms = 400, int rounds = 4]) async {
      for (var i = 0; i < rounds; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(Duration(milliseconds: ms));
      }
    }

    var n = 0;
    Future<void> shot(String name) async {
      n++;
      if (out != null) {
        await saveShot(
          tester,
          key,
          '$out/${n.toString().padLeft(2, '0')}-$name.png',
        );
      }
    }

    Future<void> tap(String text, {bool exact = false}) async {
      final f = exact ? find.text(text) : find.textContaining(text);
      expect(f, findsWidgets, reason: 'looking for "$text"');
      // what is on screen: the number pad's Build stays in the sheet
      // that has slid away below
      final hit = f.hitTestable();
      await tester.tap(
        (hit.evaluate().isEmpty ? f : hit).last,
        warnIfMissed: false,
      );
      await settle();
    }

    // every grade types its answer on the number pad, then Build
    Future<void> answer(int v) async {
      final rub = find.byKey(const ValueKey('pad-rub'));
      expect(rub, findsOneWidget, reason: 'the number pad for $v');
      for (var i = 0; i < 6; i++) {
        await tester.tap(rub);
      }
      for (final d in '$v'.split('')) {
        await tester.tap(find.byKey(ValueKey('pad-$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('pad-go')));
    }

    await settle(300, 8);
    await settle(500, 3);
    expect(find.textContaining('Welcome to Maple Valley'), findsOneWidget);
    await shot('arrive');
    await tap('Hello!');
    await tap('Me?!');
    await tap('Let’s do it');
    await shot('name');
    await tester.tap(
      find
              .byKey(const ValueKey('town-name-T00'))
              .hitTestable()
              .evaluate()
              .isEmpty
          ? find
                .byWidgetPredicate((w) => '${w.key}'.contains('town-name-T'))
                .first
          : find.byKey(const ValueKey('town-name-T00')),
    );
    await settle();
    await tap('That’s it!');
    await settle(500, 3);
    await tap('Show me');
    await shot('plot');

    final s = screenKey.currentState!;
    final game = s.game!;
    await tester.tapAt(game.town.toScreen(game.town.plotCenter));
    await settle();
    expect(find.text('What shall we build here?'), findsOneWidget);
    await shot('choose');
    await tap('Mayor\'s house');
    await settle(500, 3);
    expect(find.textContaining('Ready, Mayor?'), findsOneWidget);
    await shot('ready');
    await tap('Let’s build');
    await settle(600, 5);

    // walls: whole or part?
    expect(find.textContaining('the whole, or a part?'), findsOneWidget);
    await shot('whole-or-part');
    await tap('A part');
    await settle(800, 5);

    // walls: 2nd grade counts clay blocks, 24 + 13 (doc 3, D-2026-12-24-07).
    // First a wrong answer, then fix it.
    expect(
      find.textContaining('How many blocks does the wall have in all?'),
      findsOneWidget,
    );
    await shot('walls-question');
    const wrong = 4;
    await answer(wrong);
    await settle(500, 5);
    expect(
      find.textContaining(
        'that makes $wrong blocks. Should it be more or fewer?',
      ),
      findsOneWidget,
    );
    await shot('walls-wrong');
    await tap('🔧 Fix it');
    await answer(37);
    await settle(600, 6);
    await shot('walls-right');
    await settle(600, 4);

    // roof and chimney: answer whatever is right
    for (final piece in ['roof', 'chimney']) {
      final truth = piece == 'roof'
          ? game.site.truth.roof
          : game.site.truth.chimneyTop;
      await settle(400, 3);
      expect(
        find.byKey(const ValueKey('pad-go')),
        findsOneWidget,
        reason: 'the $piece pad',
      );
      if (piece == 'roof') await shot('roof-question');
      await answer(truth.round());
      // the "Therefore…" line (point 14) comes first, ~2.2 s
      await settle(500, piece == 'roof' ? 13 : 12);
      // "How did you get it?" may come up after a clean answer
      if (find.text('Skip').evaluate().isNotEmpty) {
        await shot('how-did-you');
        await tap('Skip');
      }
    }
    expect(find.text('Finished!'), findsOneWidget);
    await shot('finished');
    await settle(800, 8);
    expect(find.textContaining('Welcome home, Mayor!'), findsOneWidget);
    await shot('welcome-home');
    await tap('Yay!');
    await tap('OK!');
    await settle(400, 3);
    expect(find.text('Build').hitTestable(), findsOneWidget);
    await shot('free-play');

    // the catalogue
    await tap('Build', exact: true);
    expect(find.text('What shall we build?'), findsOneWidget);
    await shot('build-menu');
    await tap('Farm');
    await shot('build-menu-farm');
    await tap('Homes');
    await tap('Family cottage');
    await settle();
    expect(find.text('You’ll work out'), findsOneWidget);
    await shot('learn');
    await tap('Place it');
    await settle(400, 4);
    expect(find.textContaining('The Lee family is moving to'), findsWidgets);
    expect(find.text('Place here'), findsOneWidget);
    await shot('placing');
    await tap('Place here');
    await settle(400, 3);
    expect(
      find.textContaining('Great spot for the family cottage'),
      findsOneWidget,
    );
    await shot('placed');
    await tap('Let’s build');
    await settle(700, 6);
    expect(find.text('Family cottage'), findsOneWidget);
    await shot('cottage-question');

    // answer each cottage piece right
    final flow = s.flow!;
    for (var i = 0; i < 4; i++) {
      await settle(400, 3);
      final log = flow.session.log.last;
      await answer(log.answer);
      await settle(600, 6);
      if (i == 1) await shot('cottage-stage');
    }
    await settle(600, 4);
    await shot('cottage-finished');
    await settle(900, 6);
    // the new family moves in and says thank you
    expect(find.textContaining('The Lee family has moved in!'), findsOneWidget);
    await tap('Welcome to town!');
    await settle(600, 4);
    await shot('town-with-cottage');
    expect(flow.state.built, containsAll(['B01', 'B02']));

    // leave nothing ticking
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  });
}
