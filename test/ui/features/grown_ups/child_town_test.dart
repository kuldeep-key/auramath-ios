import 'package:auramath/routing/paths.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_glance.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:auramath/ui/features/grown_ups/grown_up_routes.dart';
import 'package:auramath/ui/features/grown_ups/views/child_town_screen.dart';
import 'package:auramath/ui/features/grown_ups/views/grown_up_home_screen.dart';
import 'package:auramath/ui/features/grown_ups/views/learning_screen.dart';
import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/l10n/app_localizations.dart';
import 'package:auramath/l10n/app_localizations_en.dart';
import 'package:auramath/ui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../helpers/shots.dart';
import 'gu_fakes.dart';

// The child's town from the Family area (dev slice, flag `build_loop`):
// a row on the child's page, a route behind the flag, and the town shown
// to look at only. What the town screen itself does for someone looking
// in is under test with the town (town_visit_test).

final _now = DateTime.now();
final today = DateTime(_now.year, _now.month, _now.day);

/// Aarav's town on the server: his house and the cottage, a barn begun.
void town(Gu g, List<DateTime> days) =>
    g.server.on('GET /api/children/child-1/town', {
      'state': {
        'v': 1,
        'savedAt': 5,
        'seeds': 45,
        'visits': [for (final d in days) DateFormat('yyyy-MM-dd').format(d)],
        'house': {'pieces': 3, 'done': true},
        'builds': [
          {'id': 'B01', 'at': 1},
          {'id': 'B02', 'at': 2},
        ],
        'placed': [
          {'id': 'B02', 'i': 8, 'j': 12, 'stage': 4, 'done': true},
          {'id': 'B04', 'i': 3, 'j': 12, 'stage': 1, 'done': false},
        ],
      },
    });

late TownContent content;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => content = await TownContent.load());

  /// The Family area's own routes, opened at [at].
  Widget area(Gu g, String at) => MaterialApp.router(
    theme: buildAuraTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: GoRouter(initialLocation: at, routes: grownUpRoutes(g.deps)),
  );

  group('the row on the child’s page', () {
    Widget screen(Gu g, {required bool town}) => LearningScreen(
      childId: 'child-1',
      family: g.deps.family,
      repo: g.repo,
      town: town ? TownRepository(g.deps.client, g.store) : null,
      content: () async => content,
    );

    testWidgets('not there with the town off', (tester) async {
      final g = await Gu.make(tester);
      await tester.pumpWidget(shotApp(screen(g, town: false)));
      await tester.pumpAndSettle();
      expect(find.text("See Aarav's town"), findsNothing);
      // the picture and each detail open the details, as before
      expect(find.byIcon(Icons.chevron_right_rounded), findsWidgets);
      expect(find.text('Name, age and grade'), findsOneWidget);
    });

    testWidgets('at every size, and it opens the town', (tester) async {
      final g = await Gu.make(tester);
      town(g, [today]);
      await shotAllSizes(
        tester,
        'grown_ups_learning_town',
        screen(g, town: true),
      );
      expect(find.text('What Aarav has built in Sunny Meadow'), findsOneWidget);
      await tester.ensureVisible(find.text("See Aarav's town"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("See Aarav's town"));
      await tester.pumpAndSettle();
      expect(
        find.text('went to ${Paths.childTown('child-1')}'),
        findsOneWidget,
      );
    });
  });

  group('how the child is doing, with the town on', () {
    Future<void> open(WidgetTester tester, Gu g) async {
      await tester.runAsync(loadAppFonts);
      await tester.pumpWidget(
        shotApp(
          LearningScreen(
            childId: 'child-1',
            family: g.deps.family,
            repo: g.repo,
            town: TownRepository(g.deps.client, g.store),
            content: () async => content,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the days they came and what they built, no count', (
      tester,
    ) async {
      final g = await Gu.make(tester);
      town(g, [today]);
      await open(tester, g);
      expect(find.text('In town this week'), findsOneWidget);
      expect(find.text(DateFormat.E().format(today)), findsOneWidget);
      expect(find.text('The mayor’s house, Family cottage'), findsOneWidget);
      expect(find.text('Barn'), findsOneWidget); // building now
      // not the lessons they no longer have, nor any number
      expect(find.text('Working on'), findsNothing);
      expect(find.text('Now'), findsNothing);
      expect(find.textContaining('first lesson'), findsNothing);
      expect(find.textContaining('45'), findsNothing);
    });

    testWidgets('not this week, and never', (tester) async {
      final g = await Gu.make(tester);
      town(g, [DateTime(2026, 1, 5)]);
      await open(tester, g);
      expect(find.text('Not this week'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      g.server.on('GET /api/children/child-1/town', {'state': null});
      await open(tester, g);
      expect(
        find.text("This fills in after Aarav's first day in town."),
        findsOneWidget,
      );
    });

    testWidgets('the server not reached: it says so, not "nothing yet"', (
      tester,
    ) async {
      final g = await Gu.make(tester);
      await open(tester, g);
      expect(find.text("Couldn't load progress"), findsOneWidget);
      expect(find.text('Nothing yet'), findsNothing);
    });

    testWidgets('the child not read: the page says so and can try again', (
      tester,
    ) async {
      final g = await Gu.make(tester);
      town(g, [today]);
      g.server.on('GET /api/children', {'error': 'down'}, status: 500);
      await open(tester, g);
      expect(tester.takeException(), isNull);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('one way to change the details', (tester) async {
      final g = await Gu.make(tester);
      town(g, [today]);
      await open(tester, g);
      // the pencil on the picture and the arrows on the rows are gone
      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
      await tester.tap(find.text('First name'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(LearningScreen), findsOneWidget);
      await tester.ensureVisible(find.text("Change Aarav's details"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Change Aarav's details"));
      await tester.pumpAndSettle();
      expect(
        find.text('went to ${Paths.editChild('child-1')}'),
        findsOneWidget,
      );
    });
  });

  group('the card in the Family area', () {
    testWidgets('when they were last in town, not their lessons', (
      tester,
    ) async {
      final g = await Gu.make(tester);
      town(g, [today]);
      g.server.on('GET /api/children/child-2/town', {'state': null});
      await tester.pumpWidget(
        shotApp(
          GrownUpHomeScreen(
            account: g.deps.account,
            family: g.deps.family,
            repo: g.repo,
            town: TownRepository(g.deps.client, g.store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('In town today'), findsOneWidget);
      expect(find.textContaining('Not in town yet'), findsOneWidget);
      expect(find.textContaining('session'), findsNothing);
    });

    test('in words, for any day', () {
      final l = AppLocalizationsEn();
      final now = DateTime(2026, 12, 17, 9); // a Thursday
      String say(DateTime d) => lastInTown(l, TownGlance(days: [d]), now);
      expect(say(DateTime(2026, 12, 17)), 'In town today');
      expect(say(DateTime(2026, 12, 16)), 'In town yesterday');
      expect(say(DateTime(2026, 12, 11)), 'Last in town on Friday');
      // a week ago: "Thursday" would read as today's
      expect(say(DateTime(2026, 12, 10)), 'Last in town on Dec 10');
      expect(lastInTown(l, null, now), 'Not in town yet');
    });

    test('a town that does not read leaves out only what is wrong', () {
      final g = TownGlance.of({
        'visits': ['2026-12-14', 3, 'x', '2026-12-12', '2026-12-14'],
        'house': {'pieces': 2, 'done': false},
        'builds': 'no',
        'placed': [
          {'id': 'B02', 'done': true},
          {'id': 4},
        ],
      })!;
      expect(g.days, [DateTime(2026, 12, 12), DateTime(2026, 12, 14)]);
      expect(g.built, ['B02']);
      expect(g.building, ['B01']);
    });
  });

  group('the route', () {
    testWidgets('with the town off it goes to the Family area', (tester) async {
      final g = await Gu.make(tester);
      await tester.pumpWidget(area(g, Paths.childTown('child-1')));
      await tester.pumpAndSettle();
      expect(find.byType(ChildTownScreen), findsNothing);
      expect(find.byType(GrownUpHomeScreen), findsOneWidget);
    });

    testWidgets('with it on: this child’s town, to look at', (tester) async {
      final g = await Gu.make(tester);
      // the server turns the town on
      g.server.on('GET /api/flags', {
        'flags': {'build_loop': true},
      });
      await tester.runAsync(g.deps.flags.refresh);
      await tester.pumpWidget(area(g, Paths.childTown('child-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final town = tester.widget<TownScreen>(find.byType(TownScreen));
      expect((town.visitOf, town.childId), ('Aarav', 'child-1'));
      expect(town.repository, isA<TownRepository>());
    });
  });

  testWidgets('a child who is not in this family: back to the Family area', (
    tester,
  ) async {
    final g = await Gu.make(tester);
    await tester.pumpWidget(
      shotApp(
        ChildTownScreen(
          childId: 'someone-else',
          family: g.deps.family,
          town: TownRepository(g.deps.client, g.store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TownScreen), findsNothing);
    expect(find.text('went to ${Paths.grownUps}'), findsOneWidget);
  });
}
