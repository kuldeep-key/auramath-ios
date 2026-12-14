import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../deps.dart';
import '../../../routing/paths.dart';
import '../../core/motion/screen_motion.dart';
import 'ui/town_screen.dart';

// DEV SLICE (flag `build_loop`) — the town, Sunny Meadow: the whole v5
// build loop on one screen. Guarded by the flag: with it off, the route
// redirects Home, so nothing is reachable and the app is unchanged.
//
// For trying things out, as the v5 demo's own links: `?band=A..D` picks
// the number sets, `?start=town` opens with the mayor's house built, and
// `?day=<seconds>` sets how long a town day lasts, and
// `?sitecheck=carts|pegs|planks` tries a site check in the first build.
List<RouteBase> buildLoopRoutes(Deps deps) {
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
            band: const {'A', 'B', 'C', 'D'}.contains(band) ? band! : 'B',
            startInTown: q['start'] == 'town',
            tryCheck: q['sitecheck'],
            dayLength: day == null
                ? const Duration(minutes: 30)
                : Duration(seconds: day),
            onHome: () => context.go(Paths.home),
          ),
        );
      },
    ),
  ];
}
