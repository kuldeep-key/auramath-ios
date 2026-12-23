import 'dart:convert';

import 'package:auramath/main.dart' as app;
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

/// A look round every screen, for checking the farm valley look by eye: a
/// grown-up sets up and hands over, then the child plays the town (the
/// mayor's house, a wrong answer, the help, a build from the menu, placing
/// it). Each new screen prints `SHOT <n> <name>` and holds still for a
/// moment, so a watcher can take the simulator's picture.
///
/// Fresh install, a local backend on :8080, then `flutter test
/// integration_test/fv_tour_test.dart -d DEVICE
/// --dart-define-from-file=env/dev.json --dart-define=FLAGS=build_loop`.
const _api = 'http://localhost:8080';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('farm valley tour', (tester) async {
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
    // say every error in full, and go on: this is a look round, not a test
    // of one thing
    final errors = <String>[];
    final before = FlutterError.onError;
    FlutterError.onError = (d) {
      errors.add(d.exceptionAsString());
      // ignore: avoid_print
      print('TOUR error: ${d.exceptionAsString()}\n${d.stack}');
    };
    addTearDown(() => FlutterError.onError = before);

    Future<void> hold(int ms) async {
      for (var i = 0; i < ms ~/ 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    List<String> onScreen() => [
      for (final e in find.byType(Text).hitTestable().evaluate())
        ?(e.widget as Text).data,
    ];

    var shots = 0;
    final seen = <String>{};
    Future<void> shot(String name) async {
      await hold(900);
      shots++;
      // ignore: avoid_print
      print('SHOT ${shots.toString().padLeft(2, '0')} $name');
      await hold(1400);
    }

    Future<bool> tapText(String l) async {
      final f = find.text(l).hitTestable();
      if (f.evaluate().isEmpty) return false;
      await tester.tap(f.last, warnIfMissed: false);
      await hold(700);
      return true;
    }

    // ---- a grown-up sets up, by whatever the screen asks
    const buttons = [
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
          joined.toLowerCase().contains('old')) {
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
    expect(find.byType(TownScreen), findsOneWidget, reason: '${onScreen()}');

    // ---- the town
    final town = tester.state<TownScreenState>(find.byType(TownScreen));
    TownUi ui() => town.ui;
    await hold(4000);
    await shot('town arrive');
    final tried = <String, Set<int>>{};
    var built = 0;
    for (var step = 0; step < 140; step++) {
      await hold(500);
      final u = ui();
      final texts = onScreen();
      final key = [
        u.helper?.text,
        u.sheetOpen,
        u.ctrls.runtimeType,
        u.topTitle,
        u.placeTip,
        u.coach,
      ].join('|');
      final fresh = seen.add(key);
      if (u.helper != null) {
        if (fresh) await shot('helper ${u.helper!.text}');
        final b = u.helper!.buttons;
        if (b.isEmpty) continue;
        // a wrong answer: "Show me" once, to see the worked steps
        final i = b.indexWhere((x) => x.label.contains('Show me'));
        await tapText(b[i >= 0 && built == 0 ? i : b.length - 1].label);
        continue;
      }
      if (u.sheetOpen) {
        if (fresh) await shot('sheet ${texts.take(3).join(' / ')}');
        // the build menu: the first thing that can be built
        for (final name in ['Vegetable patch', 'Cottage', 'Barn', 'Orchard']) {
          if (await tapText(name)) break;
        }
        await hold(600);
        for (final b in ['Build it', 'Build', 'Start', 'Let’s build', 'OK']) {
          if (await tapText(b)) break;
        }
        continue;
      }
      if (u.placeButtons) {
        if (fresh) await shot('placing ${u.placeTip}');
        await tapText('Place here');
        continue;
      }
      switch (u.ctrls) {
        case TileCtrls(:final values, :final onPick):
          if (fresh) await shot('question ${u.topTitle}');
          final t = tried.putIfAbsent(key, () => {});
          final v = values.firstWhere((x) => !t.contains(x));
          t.add(v);
          if (!await tapText('$v')) onPick(v);
          await hold(1200);
        case AskCtrls(:final options, :final onPick):
          if (fresh) await shot('site check');
          final t = tried.putIfAbsent(key, () => {});
          final v = options.firstWhere((x) => !t.contains(x));
          t.add(v);
          onPick(v);
          await hold(1200);
        case SlotCtrls(:final onBuild):
          if (fresh) await shot('typed question ${u.topTitle}');
          final t = tried.putIfAbsent(key, () => {});
          var v = 1;
          while (t.contains(v)) {
            v++;
          }
          t.add(v);
          onBuild(v);
          await hold(1200);
        case StepCtrls(:final label, :final onNext):
          if (fresh) await shot('worked steps');
          if (!await tapText(label)) onNext();
        case WideCtrls(:final label, :final onTap):
          if (fresh) await shot('wide $label');
          if (!await tapText(label)) onTap();
        case TwoCtrls(:final labels, :final onPick):
          if (fresh) await shot('two ${labels.join('/')}');
          onPick(labels.length - 1);
        case ListCtrls(:final labels, :final onPick):
          if (fresh) await shot('list ${labels.first}');
          onPick(0);
        case WhyCtrls(:final onPick):
          if (fresh) await shot('why');
          onPick(null);
        case NoCtrls():
          if (u.tabBar && !u.panelOn) {
            built++;
            if (fresh) await shot('town with tab bar');
            if (built > 3) break;
            await tapText('Build');
          }
      }
      if (built > 3) break;
    }
    await shot('end');
    // ignore: avoid_print
    print('TOUR errors: ${errors.length}');
    // ignore: avoid_print
    print('TOUR done, $shots shots');
  });
}
