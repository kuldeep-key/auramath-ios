import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/child_settings.dart';
import '../../../data/repositories/child_settings_repository.dart';
import '../../../data/repositories/town_repository.dart';
import '../../../deps.dart';
import '../../../routing/paths.dart';
import '../../core/motion/screen_motion.dart';
import 'ui/town_screen.dart';

// DEV SLICE (flag `build_loop`) — the town, Sunny Meadow: the whole v5
// build loop on one screen. Guarded by the flag: with it off, the route
// redirects Home, so nothing is reachable and the app is unchanged.
//
// For trying things out, as the v5 demo's own links: `?band=A..D` picks
// the number sets (else the child's age decides), `?start=town` opens a
// new town with the mayor's house built, and
// `?day=<seconds>` sets how long a town day lasts (else the grown-up's
// town time for the child, Settings), and
// `?sitecheck=carts|pegs|planks` tries a site check in the first build.
List<RouteBase> buildLoopRoutes(Deps deps) {
  // one for the app's life: a save still on its way outlives the screen
  final town = TownRepository(deps.client, deps.store);
  final settings = ChildSettingsRepository(deps.client, deps.store);

  String? guard(BuildContext context, GoRouterState state) =>
      deps.flags.on('build_loop') ? null : Paths.home;

  return [
    GoRoute(
      path: Paths.buildLoop,
      redirect: guard,
      pageBuilder: (context, state) {
        final q = state.uri.queryParameters;
        final band = q['band'];
        final day = int.tryParse(q['day'] ?? '');
        return MotionPage(
          key: state.pageKey,
          arrive: Arrive.fade,
          child: TownScreen(
            repository: town,
            childId: deps.account.childId,
            band: const {'A', 'B', 'C', 'D'}.contains(band) ? band : null,
            childAge: () async {
              final id = deps.account.childId;
              for (final c in await deps.family.children()) {
                if (c.id == id) return c.age;
              }
              return null;
            },
            startInTown: q['start'] == 'town',
            tryCheck: q['sitecheck'],
            dayLength: day == null
                ? const Duration(minutes: ChildSettings.defaultTownMinutes)
                : Duration(seconds: day),
            // the grown-up's town time for this child (Settings), unless
            // a length is being tried out
            dayFor: day != null
                ? null
                : () async {
                    final id = deps.account.childId;
                    ChildSettings? s;
                    if (id != null) {
                      try {
                        s = await settings
                            .load(id)
                            .timeout(const Duration(seconds: 3));
                      } on Object {
                        s = await settings.cached(id);
                      }
                    }
                    final m = s == null
                        ? ChildSettings.defaultTownMinutes
                        : s.townMinutes;
                    // no limit: night never falls
                    return m == null
                        ? const Duration(days: 365)
                        : Duration(minutes: m);
                  },
            onHome: () => context.go(Paths.home),
          ),
        );
      },
    ),
  ];
}
