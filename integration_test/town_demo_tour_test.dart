import 'dart:async';
import 'dart:convert';

import 'package:auramath/main.dart' as app;
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/features/build_loop/game/gfx.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

const _api = 'http://localhost:8080';

/// A look at the town's new demo features on a real simulator, for a
/// person to watch: Home, today's job bubbles and a job round, Goals
/// and the mayor card, drawing a road, and making a build bigger. Each
/// step prints `SHOT <n> <name>` and holds still, so a watcher can take
/// the simulator's picture. Starts from a phone already set up with a
/// child (the town on).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('town demo tour', (tester) async {
    final email = 'fv+${DateTime.now().millisecondsSinceEpoch}@example.com';
    final invited = await http.post(
      Uri.parse('$_api/api/admin/parents'),
      headers: {
        'Authorization': 'Bearer demo-operator-token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': email}),
    );
    expect(invited.statusCode, 200, reason: invited.body);

    app.main();
    await tester.pump(const Duration(seconds: 2));
    // say every error in full, and go on: a look round, not a test
    final before = FlutterError.onError;
    FlutterError.onError = (d) {
      // ignore: avoid_print
      print('TOUR error: ${d.exceptionAsString()}\n${d.stack}');
    };
    addTearDown(() => FlutterError.onError = before);
    Future<void> hold(int ms) async {
      for (var i = 0; i < ms ~/ 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    var shots = 0;
    Future<void> shot(String name) async {
      await hold(1200);
      shots++;
      // ignore: avoid_print
      print('SHOT ${shots.toString().padLeft(2, '0')} $name');
      await hold(1500);
    }

    Future<bool> tapText(String l, {bool contains = false}) async {
      final f = (contains ? find.textContaining(l) : find.text(l))
          .hitTestable();
      if (f.evaluate().isEmpty) return false;
      await tester.tap(f.last, warnIfMissed: false);
      await hold(900);
      return true;
    }

    Future<void> tapKey(String k) async {
      // a card or key below the fold (after a hint) is scrolled to first
      final f = find.byKey(ValueKey(k));
      await tester.ensureVisible(f.last);
      await hold(300);
      await tester.tap(f.hitTestable().last);
      await hold(900);
    }

    List<String> onScreen() => [
      for (final e in find.byType(Text).hitTestable().evaluate())
        ?(e.widget as Text).data,
    ];
    final seen = <String>{};
    const buttons = [
      'Set up for my child',
      'Parents and caregivers',
      'Get started',
      'Use my email',
      'Email me a sign-in link',
      'Open the link (dev only)',
      'Hand over to Mia',
      'Use a passcode',
      'I agree',
      'Agree and continue',
      'Continue',
      'Next',
      'Done',
      // the child's first run: a look and a tutor
      'This is me!',
      'This is my teacher!',
      'Choose this one',
      "Let's start",
      "Let's go",
      'Keep going',
      'Fly down to my town',
      'Let’s fly in',
    ];
    var typedName = false, typedEmail = false;
    final picked = <String>{};
    for (var step = 0; step < 60; step++) {
      await hold(600);
      if (find.byType(TownScreen).evaluate().isNotEmpty) break;
      final texts = onScreen();
      final key = texts.take(6).join('|');
      if (seen.add(key)) await shot('setup ${texts.take(2).join(' / ')}');
      final field = find.byType(TextField).hitTestable();
      final joined = texts.join(' ');
      final page = texts.isEmpty ? '' : texts.first;
      if (field.evaluate().isNotEmpty &&
          !typedName &&
          joined.toLowerCase().contains('name')) {
        await tester.enterText(field.first, 'Mia');
        typedName = true;
        await hold(400);
      } else if (field.evaluate().isNotEmpty &&
          !typedEmail &&
          joined.toLowerCase().contains('email')) {
        await tester.enterText(field.first, email);
        typedEmail = true;
        await hold(400);
      }
      // the grown-up's lock: four digits, then the same four again
      final pad = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'];
      if (pad.every(texts.contains)) {
        if (find.text('2').hitTestable().evaluate().isNotEmpty) {
          for (final d in '2468'.split('')) {
            await tapText(d);
          }
          continue;
        }
      }
      if (find.text('7').hitTestable().evaluate().isNotEmpty &&
          (joined.toLowerCase().contains('old') || texts.contains('Age'))) {
        await tapText('7');
      }
      // the consent tick sits below the fold: scroll to it, once
      final tick = find.textContaining('parent or guardian');
      if (tick.evaluate().isNotEmpty && picked.add('tick|$page')) {
        await tester.ensureVisible(tick.first);
        await hold(500);
        await shot('setup consent');
        await tester.tap(tick.first, warnIfMissed: false);
        await hold(500);
      }
      // a choice on this page: once, then the page's own button
      for (final c in ["I'm not sure", 'Catch up', 'Surprise me']) {
        if (picked.add('$page|$c') && await tapText(c)) break;
      }
      var tapped = false;
      for (final b in buttons) {
        if (await tapText(b)) {
          tapped = true;
          break;
        }
      }
      if (!tapped) {
        // ignore: avoid_print
        print('TOUR stuck on: $texts');
        await hold(1500);
      }
    }
    expect(find.byType(TownScreen), findsOneWidget);
    final screen = tester.state<TownScreenState>(find.byType(TownScreen));
    final flow = screen.flow!;

    /// Taps the bubble over job [id] on the map (doc 6: no list).
    Future<bool> tapPin(String id) async {
      final town = flow.town;
      final pin = town.jobPins.where((p) => p.id == id).firstOrNull;
      if (!town.jobPinsVisible || pin == null) return false;
      await tester.tapAt(town.toScreen(pin.at + const Offset(0, -24)));
      await hold(1200);
      return true;
    }

    final ui = screen.ui;
    final town = flow.town;
    flow.startDayAfresh();

    // a job round or the basket on screen: answer the question showing
    Future<bool> answerRound({bool missFirst = false}) async {
      final q = find.byKey(const ValueKey('job-question')).hitTestable();
      if (q.evaluate().isEmpty) return false;
      final text = tester.widget<Text>(q.first).data;
      final round = flow.lastRound ?? const [];
      final now = round.where((x) => x.text == text).firstOrNull;
      if (now == null) return false;
      // with the question spec's cards (job_pictures): tap a card, no pad
      final choices = now.choices;
      if (choices != null) {
        final wrong = choices.where((c) => !now.isRight(c)).firstOrNull;
        if (missFirst && wrong != null) {
          await tapKey('job-card-$wrong');
          await hold(800);
          await shot('a miss on a card: the hint');
        }
        await tapKey('job-card-${now.answer}');
        await hold(1800);
        return true;
      }
      if (missFirst) {
        for (final d in '${now.answer + 1}'.split('')) {
          await tapKey('job-key-$d');
        }
        await tapKey('job-check');
        await shot('a miss: the hint, no "Not quite"');
      }
      for (final d in '${now.answer}'.split('')) {
        await tapKey('job-key-$d');
      }
      await tapKey('job-check');
      await hold(1800);
      return true;
    }

    // drives the town on until it is the child's own (the tab bar, nothing
    // asked): the house, the first day, whatever the fox asks
    Future<void> drive({int steps = 120}) async {
      for (var i = 0; i < steps; i++) {
        await hold(500);
        final h = ui.helper;
        final key = [h?.text, ui.sheetOpen, ui.ctrls.runtimeType].join('|');
        final fresh = seen.add(key);
        final home = flow.state.built.contains('B01');
        if (home && ui.tabBar && h == null && !ui.sheetOpen && !ui.panelOn) {
          return;
        }
        // the mayor's look, a page over the town: the one picked
        if (await tapText('This is me!')) {
          await hold(1200);
          continue;
        }
        if (ui.sheetOpen) {
          if (await answerRound()) continue;
          if (fresh) await shot('sheet');
          // naming the town: the first name offered, then "That's it!"
          final texts = onScreen();
          final title = texts.indexOf('Name your town');
          if (title >= 0 && title + 1 < texts.length) {
            await tapText(texts[title + 1]);
            await shot('a name picked');
            await tapText('That’s it!');
            continue;
          }
          for (final b in [
            'Build it piece by piece',
            'Tick it off ✓',
            'Thank you!',
            'Let’s go!',
            'Back to town',
            'Back to my town',
          ]) {
            if (await tapText(b)) break;
          }
          continue;
        }
        if (h != null && h.buttons.isNotEmpty) {
          if (fresh) await shot('fox: ${h.text}');
          await tapText(h.buttons.last.label);
          continue;
        }
        final answer = flow.session.log.isEmpty
            ? null
            : flow.session.log.last.answer;
        switch (ui.ctrls) {
          case TileCtrls(:final onPick):
            if (fresh) await shot('house question: ${ui.topTitle}');
            if (answer != null) onPick(answer);
            await hold(1500);
          case SlotCtrls(:final onBuild):
            if (fresh) await shot('house question: ${ui.topTitle}');
            if (answer != null) onBuild(answer);
            await hold(1500);
          case AskCtrls(:final options, :final onPick):
            if (fresh) await shot('site check');
            onPick(options.first);
            await hold(1500);
          case StepCtrls(:final onNext):
            onNext();
          case WideCtrls(:final onTap):
            onTap();
          case TwoCtrls(:final labels, :final onPick):
            onPick(labels.length - 1);
          default:
            // the mayor's plot waits for a tap ("The mayor needs a house!")
            if (!home && h == null) {
              if (fresh) await shot('the mayor needs a house');
              await tester.tapAt(town.toScreen(town.plotCenter));
              await hold(1200);
            }
        }
      }
    }

    await drive();
    await shot('town');

    // today's jobs, as bubbles on the map
    await shot('todays jobs');
    final todo = flow.jobsToday.where(
      (j) => !flow.jobsDone.contains(j.id) && !j.build,
    );
    if (todo.isNotEmpty && await tapPin(todo.first.id)) {
      final job = todo.first;
      await shot('job round: ${job.title}');
      for (var q = 0; q < job.questions; q++) {
        await answerRound(missFirst: q == 0);
      }
      await shot('thank you, mayor');
      await tapText('Tick it off ✓');
      await hold(2500);
      await shot('coins and confetti');
    }

    // the pins over the jobs still to do
    await hold(1500);
    await shot('job pins on the map');

    // Goals and the mayor card
    await tapText('Goals');
    await shot('my goals and the level road');
    await tapKey('goals-card');
    await shot('mayor card');
    await tester.drag(
      find.text('My Learning Garden').hitTestable(),
      const Offset(0, -300),
      warnIfMissed: false,
    );
    await hold(600);
    await shot('mayor card: lanterns, scrapbook, trophies');
    await tapText('Back to my town');

    // a road
    await tapText('Build');
    await shot('build menu');
    await tapKey('menu-road');
    await shot('draw a road');
    (int, int)? start;
    for (var i = 4; i < 30 && start == null; i++) {
      for (var j = 4; j < 30 && start == null; j++) {
        var ok = true;
        for (var k = 0; k < 4; k++) {
          if (town.roadProblem(i + k, j) != null) ok = false;
        }
        if (ok) start = (i, j);
      }
    }
    if (start != null) {
      final (i0, j0) = start;
      unawaited(town.lookAt(i0, j0, 4, 1, toScale: 1.6, fy: 0.45, ms: 700));
      await hold(900);
      for (var k = 0; k < 4; k++) {
        flow.roadAt(
          town.toScreen(iso((i0 + k) * 4 + 2.0, j0 * 4 + 2.0)),
          start: k == 0,
        );
        await hold(250);
      }
      flow.placePointerUp();
      await shot('nice road');
    }
    await tapText('✓ Done');
    await hold(1200);

    // make a finished build bigger
    final built = town.placed.where((p) => p.done && p.size < 3);
    if (built.isNotEmpty) {
      final p = built.first;
      unawaited(
        town.lookAt(p.i, p.j, p.w, p.h, toScale: 1.4, fy: 0.5, ms: 700),
      );
      await hold(900);
      flow.tapMap(town.placedBounds(p).center);
      await hold(1500);
      await shot('build card: size and make it bigger');
      await tapText('⬆ Make it bigger');
      await shot('benny’s questions');
      for (var q = 0; q < 2; q++) {
        for (final d in '${flow.lastRound![q].answer}'.split('')) {
          await tapKey('job-key-$d');
        }
        await tapKey('job-check');
        await hold(1800);
      }
      await tapText('Tick it off ✓');
      await hold(3000);
      await shot('it got bigger');
      await tapText('Hooray!');
    }

    // a later day (the town's day 6): the jobs that open later. With the
    // question spec's flags on they come with pictures and cards, and the
    // puzzle job is on the list.
    final today = DateTime.now();
    flow.visits.insertAll(0, [
      for (var d = 5; d >= 1; d--)
        DateTime(today.year, today.month, today.day - d),
    ]);
    for (final id in ['bakery', 'market', 'puzzle']) {
      final job = flow.jobsToday.where((j) => j.id == id).firstOrNull;
      if (job == null || flow.jobsDone.contains(id)) continue;
      await shot('day 6 jobs');
      // past the first 4, a job's bubble waits for one to be done
      if (!await tapPin(id)) continue;
      for (var q = 0; q < (flow.lastRound?.length ?? job.questions); q++) {
        await shot('$id question ${q + 1}');
        if (!await answerRound(missFirst: q == 0)) break;
      }
      await shot('$id done');
      await tapText('Tick it off ✓');
      await hold(2500);
    }
    await shot('end');
    // ignore: avoid_print
    print('TOUR done, $shots shots');
  });
}
