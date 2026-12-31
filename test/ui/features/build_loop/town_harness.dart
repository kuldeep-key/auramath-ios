import 'dart:io';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/l10n/app_localizations.dart';
import 'package:auramath/ui/core/parts/speak_button.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/flow/town_flow.dart';
import 'package:auramath/ui/features/build_loop/game/town_game.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shot_helper.dart';

/// Test-only: the town screen on a phone-sized view, with helpers to tap
/// what a child would tap, let the game's clock run, and (with TOWN_SHOTS
/// set) save a picture of a step.
class TownHarness {
  TownHarness(this.tester, this.prefix);
  final WidgetTester tester;
  final String prefix;
  final _boundary = GlobalKey();
  var _screen = GlobalKey<TownScreenState>();
  final _out = Platform.environment['TOWN_SHOTS'];
  int _n = 0;

  TownGame get game => _screen.currentState!.game!;
  TownFlow get flow => _screen.currentState!.flow!;

  Future<void> open({
    String band = 'B',
    bool startInTown = false,
    Duration dayLength = const Duration(minutes: 30),
    String? tryCheck,
    TownRepository? repository,
    String? childId,
    DateTime Function()? now,
    VoidCallback? onHome,
    String? visitOf,
    Size size = const Size(393, 852),
    EdgeInsets padding = const EdgeInsets.only(top: 50, bottom: 26),
    bool isHome = false,
    TownHelps? helps,
    void Function(String)? said,
    Future<({int? age, String? year})> Function()? childGrade,
    bool restHalfway = false,
    bool buyLand = false,
    bool firstDay = false,
    Future<void> Function()? onPickLook,
    double textScale = 1,
    TownSpec spec = const TownSpec(),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // an asset cached by an earlier test in this file belongs to that
    // test's clock, and would never arrive on this one's
    rootBundle.clear();
    await tester.runAsync(loadNunito);
    await tester.pumpWidget(
      ReadAloud(
        say: said ?? (_) {},
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: padding,
              textScaler: TextScaler.linear(textScale),
            ),
            child: RepaintBoundary(
              key: _boundary,
              child: TownScreen(
                key: _screen = GlobalKey<TownScreenState>(),
                band: childGrade == null || spec.trickyOne ? band : null,
                childGrade: childGrade,
                helpsFor: helps == null ? null : () async => helps,
                startInTown: startInTown,
                dayLength: dayLength,
                restHalfway: restHalfway,
                buyLand: buyLand,
                firstDay: firstDay,
                tryCheck: tryCheck,
                repository: repository,
                childId: childId,
                now: now,
                visitOf: visitOf,
                onHome: onHome ?? () {},
                isHome: isHome,
                onPickLook: onPickLook,
                spec: spec,
              ),
            ),
          ),
        ),
      ),
    );
    await settle(300, 8);
  }

  /// Real time for asset decoding, then frames on the game's clock.
  Future<void> settle([int ms = 400, int rounds = 4]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(Duration(milliseconds: ms));
    }
  }

  Future<void> shot(String name, {double pixelRatio = 1}) async {
    _n++;
    final out = _out;
    if (out == null) return;
    await saveShot(
      tester,
      _boundary,
      '$out/$prefix-${_n.toString().padLeft(2, '0')}-$name.png',
      pixelRatio: pixelRatio,
    );
  }

  /// Taps the bubble over job [id] on the map, as a child's finger
  /// would (doc 6: today's jobs are bubbles, with no list).
  Future<void> tapPin(String id) async {
    final town = game.town;
    expect(town.jobPinsVisible, isTrue, reason: 'bubbles for "$id"');
    final pin = town.jobPins.firstWhere((p) => p.id == id);
    flow.tapMap(town.toScreen(pin.at + const Offset(0, -24)));
    await settle(500, 3);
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

  /// Grandpa Bramble's welcome and naming the town (the first sign), up
  /// to "Every mayor needs a home".
  Future<void> meet() async {
    await tap('Hello!');
    await tap('Me?!');
    await tap('Let’s do it');
    await tester.tap(
      find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('town-name-T'),
          )
          .first,
    );
    await settle();
    await tap('That’s it!');
    await settle(500, 3);
  }

  /// Gives [v] as the answer: on the number pad (every grade types its
  /// numbers), or, where choice tiles show (a site check, the answer cards
  /// behind their switch), on its tile.
  Future<void> answer(int v) async {
    final tile = find.byKey(ValueKey('tile-$v'));
    if (tile.evaluate().isNotEmpty) {
      await tester.tap(tile);
      await settle(500, 6);
      return;
    }
    await type(v);
    final go = find.byKey(const ValueKey('pad-go'));
    expect(go, findsOneWidget, reason: 'the pad for $v');
    await tester.ensureVisible(go);
    await tester.pump();
    await tester.tap(go);
    await settle(500, 6);
  }

  /// Types [v] on the open number pad, after rubbing out what is there.
  Future<void> type(int v) async {
    final rub = find.byKey(const ValueKey('pad-rub'));
    expect(rub, findsOneWidget, reason: 'the number pad');
    // on the smallest phones the sheet scrolls to its last row
    await tester.ensureVisible(rub);
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.tap(rub);
    }
    for (final d in '$v'.split('')) {
      final key = find.byKey(ValueKey('pad-$d'));
      await tester.ensureVisible(key);
      await tester.pump();
      await tester.tap(key);
      await tester.pump();
    }
  }

  /// Taps the mayor's plot on the map.
  Future<void> tapPlot() async {
    await tester.tapAt(game.town.toScreen(game.town.plotCenter));
    await settle();
  }

  /// Unmounts the screen and lets every pending timer run out.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  }
}
