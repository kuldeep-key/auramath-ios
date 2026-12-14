import 'package:auramath/l10n/app_localizations.dart';
import 'package:flame/game.dart';
import 'package:auramath/ui/features/build_loop/build_loop_content.dart';
import 'package:auramath/ui/features/build_loop/build_loop_controller.dart';
import 'package:auramath/ui/features/build_loop/town/plot_component.dart';
import 'package:auramath/ui/features/build_loop/town/town_game.dart';
import 'package:auramath/ui/features/build_loop/views/job_screen.dart';
import 'package:auramath/ui/features/build_loop/views/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// DEV SLICE (flag `build_loop`): town → Today's jobs → a bar-model job →
/// a right answer builds the piece; the town then shows it built.
void main() {
  Widget host(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  setUp(() {
    // a wide, tall surface so every card and the jobs sheet fit
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  // The Flame town runs a continuous game loop, so never pumpAndSettle it:
  // pump fixed durations instead.
  testWidgets('the Flame town shows the HUD and opens a job from the sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = BuildLoopController(seed: 1);
    BuildJob? played;
    await tester.pumpWidget(
      host(
        TownScreen(
          controller: controller,
          onPlay: (j) => played = j,
          onHome: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // the Flame world and the HUD are up
    expect(
      find.byWidgetPredicate((w) => w is GameWidget),
      findsOneWidget,
    );
    expect(find.text('Maple Hill'), findsOneWidget);
    expect(find.textContaining('🌱'), findsOneWidget);

    await tester.tap(find.byKey(const Key('todaysJobs')));
    await tester.pump(); // open the sheet
    await tester.pump(const Duration(milliseconds: 400));
    // all three Now-scope jobs, no multiplication
    expect(find.byKey(const Key('job-wall')), findsOneWidget);
    expect(find.byKey(const Key('job-plank')), findsOneWidget);
    expect(find.byKey(const Key('job-order')), findsOneWidget);
    await tester.tap(find.byKey(const Key('job-plank')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(played?.id, 'plank'); // reaches the solve flow
  });

  testWidgets('the Flame town loads one building plot per job', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = BuildLoopController(seed: 1);
    String? tapped;
    final game = TownGame(
      plots: const [
        (jobId: 'wall', col: 1, row: 1),
        (jobId: 'plank', col: 3, row: 2),
        (jobId: 'order', col: 2, row: 4),
      ],
      isBuilt: controller.isBuilt,
      onTapPlot: (id) => tapped = id,
    );
    await tester.pumpWidget(host(GameWidget(game: game)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(game.world.children.whereType<PlotComponent>().length, 3);
    // build every plot and let the pop animation run: the drawn house,
    // shop, foundation and tiles all render without throwing
    controller
      ..markBuilt('wall')
      ..markBuilt('plank')
      ..markBuilt('order');
    game.refreshPlots();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(tapped, isNull); // nothing tapped yet
  });

  testWidgets('a right answer builds the piece; a wrong one does not', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final plank = jobById('plank'); // red 8, blue 3 shorter → 5 cm
    var built = false;
    await tester.pumpWidget(
      host(
        JobScreen(
          job: plank,
          cards: plank.cardValues, // [5, 11, 3, 8], fixed order
          onBuilt: () => built = true,
          onLeave: () {},
        ),
      ),
    );
    // the keyword trap card is there; tapping it does not build
    await tester.tap(find.byKey(const Key('card-11')));
    await tester.pump();
    expect(built, isFalse);
    expect(find.byKey(const Key('builtLabel')), findsNothing);

    // the right answer builds the piece at its size, "it fits!"
    await tester.tap(find.byKey(const Key('card-5')));
    await tester.pump();
    expect(built, isTrue);
    expect(find.byKey(const Key('builtLabel')), findsOneWidget);
    // "5 cm" shows both on the bar piece and as the caption
    expect(find.text('5 cm'), findsWidgets);
    expect(find.text('It fits! The blue plank is 5 cm.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600)); // let motion start
  });

  testWidgets('Help me reveals the hint', (tester) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final wall = jobById('wall');
    await tester.pumpWidget(
      host(
        JobScreen(
          job: wall,
          cards: wall.cardValues,
          onBuilt: () {},
          onLeave: () {},
        ),
      ),
    );
    expect(find.text(wall.hint), findsNothing);
    await tester.tap(find.byKey(const Key('helpMe')));
    await tester.pump();
    expect(find.text(wall.hint), findsOneWidget);
  });

  test('the controller marks jobs built', () {
    final c = BuildLoopController(seed: 1);
    expect(c.isBuilt('wall'), isFalse);
    expect(c.builtCount, 0);
    c.markBuilt('wall');
    expect(c.isBuilt('wall'), isTrue);
    expect(c.builtCount, 1);
    expect(c.allBuilt, isFalse);
    c
      ..markBuilt('plank')
      ..markBuilt('order');
    expect(c.allBuilt, isTrue);
  });
}
