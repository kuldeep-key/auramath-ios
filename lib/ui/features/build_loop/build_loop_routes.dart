import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../deps.dart';
import '../../../routing/paths.dart';
import '../../core/motion/screen_motion.dart';
import 'build_loop_content.dart';
import 'build_loop_controller.dart';
import 'views/job_screen.dart';
import 'views/town_screen.dart';

// DEV SLICE (flag `build_loop`) — the town and its jobs. Both routes share
// one controller, so a job built in the job screen shows as built when the
// town comes back. Guarded by the flag: with it off, the routes redirect
// Home, so nothing is reachable and the app is unchanged.
List<RouteBase> buildLoopRoutes(Deps deps) {
  final controller = BuildLoopController();

  String? guard(BuildContext context, GoRouterState state) =>
      deps.flags.on('build_loop') ? null : Paths.home;

  return [
    GoRoute(
      path: Paths.buildLoop,
      redirect: guard,
      pageBuilder: (context, state) => MotionPage(
        key: state.pageKey,
        arrive: Arrive.fade,
        child: TownScreen(
          controller: controller,
          onPlay: (job) => context.push(Paths.buildLoopJob(job.id)),
          onHome: () => context.go(Paths.home),
        ),
      ),
    ),
    GoRoute(
      path: '/build-loop/:id',
      redirect: guard,
      pageBuilder: (context, state) {
        final job = jobById(state.pathParameters['id']!);
        return MotionPage(
          key: state.pageKey,
          arrive: Arrive.fade,
          child: JobScreen(
            job: job,
            cards: controller.cards(job),
            onBuilt: () => controller.markBuilt(job.id),
            onLeave: () => context.pop(),
          ),
        );
      },
    ),
  ];
}
