import 'package:auramath/routing/paths.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:auramath/ui/features/grown_ups/grown_up_routes.dart';
import 'package:auramath/ui/features/grown_ups/views/child_town_screen.dart';
import 'package:auramath/ui/features/grown_ups/views/grown_up_home_screen.dart';
import 'package:auramath/ui/features/grown_ups/views/learning_screen.dart';
import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/l10n/app_localizations.dart';
import 'package:auramath/ui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/shots.dart';
import 'gu_fakes.dart';

// The child's town from the Family area (dev slice, flag `build_loop`):
// a row on the child's page, a route behind the flag, and the town shown
// to look at only. What the town screen itself does for someone looking
// in is under test with the town (town_visit_test).

void main() {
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
      town: town,
    );

    testWidgets('not there with the town off', (tester) async {
      final g = await Gu.make(tester);
      await tester.pumpWidget(shotApp(screen(g, town: false)));
      await tester.pumpAndSettle();
      expect(find.text("See Aarav's town"), findsNothing);
    });

    testWidgets('at every size, and it opens the town', (tester) async {
      final g = await Gu.make(tester);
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
