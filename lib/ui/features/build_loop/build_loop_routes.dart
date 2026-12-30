import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/models/child_settings.dart';
import '../../../data/repositories/account_repository.dart' show Role;
import '../../../data/repositories/child_settings_repository.dart';
import '../../../data/repositories/grown_up_repository.dart';
import '../../../data/repositories/town_repository.dart';
import '../../../deps.dart';
import '../../../routing/paths.dart';
import '../../core/motion/screen_motion.dart';
import '../../core/parts/journey_art.dart' show LookPortrait;
import 'ui/town_home_screen.dart';
import 'data/town_spec.dart';
import 'ui/town_screen.dart';

// DEV SLICE (flag `build_loop`) — the town, Sunny Meadow: the whole v5
// build loop on one screen. Guarded by the flag: with it off, the route
// redirects Home, so nothing is reachable and the app is unchanged.
//
// With the flag on the town IS the child's home (16 Dec): Home goes
// straight on to it (child_routes.dart), so the only way out of it is the
// grown-ups', to the Family area behind the passcode.
//
// For trying things out, as the v5 demo's own links: `?band=A..D` picks
// the number sets (else the child's school grade decides), `?start=town` opens a
// new town with the mayor's house built, and
// `?day=<seconds>` sets how long a town day lasts (else the grown-up's
// town time for the child, Settings), and
// `?sitecheck=carts|pegs|planks` tries a site check in the first build.
List<RouteBase> buildLoopRoutes(Deps deps) {
  // one for the app's life: a save still on its way outlives the screen
  final town = TownRepository(deps.client, deps.store);
  final settings = ChildSettingsRepository(deps.client, deps.store);
  final phone = GrownUpRepository(deps.client, deps.store);

  /// The child's settings now; as last read on this phone when the server
  /// does not answer; null when never read.
  Future<ChildSettings?> settingsNow() async {
    final id = deps.account.childId;
    if (id == null) return null;
    try {
      return await settings.load(id).timeout(const Duration(seconds: 3));
    } on Object {
      return settings.cached(id);
    }
  }

  String? guard(BuildContext context, GoRouterState state) =>
      deps.flags.on('build_loop') ? null : Paths.home;

  /// A grown-up's way in: a child's own phone has a grown-up sign in; a
  /// grown-up's goes to the passcode, and on to the Family area.
  void grownUps(BuildContext context) => context.go(
    deps.account.role == Role.device ? Paths.signIn : Paths.grownUps,
  );

  // the child's own mayor (the look they picked), never the fox: Grandpa
  // Bramble is the helper, not the mayor
  Widget mayorFace(double size) {
    final look = deps.looks.cached(deps.account.childId);
    return look == null
        ? Text('🙂', style: TextStyle(fontSize: size * 0.6))
        : LookPortrait(
            lookId: look.avatarId,
            world: look.world,
            size: size,
            framed: false,
          );
  }

  return [
    GoRoute(
      path: Paths.townHome,
      redirect: guard,
      pageBuilder: (context, state) => MotionPage(
        key: state.pageKey,
        arrive: Arrive.fade,
        child: TownHomeScreen(
          face: mayorFace,
          info: () async {
            final id = deps.account.childId;
            String? nickname;
            try {
              for (final c in await deps.family.children().timeout(
                const Duration(seconds: 3),
              )) {
                if (c.id == id) nickname = c.name;
              }
            } on Object {
              // no name: "Mayor" alone
            }
            final kept = await town.load(id, wait: const Duration(seconds: 3));
            return townHomeInfo(kept.state, nickname: nickname);
          },
          onGo: () => context.go(Paths.buildLoop),
          onGrownUps: () => grownUps(context),
        ),
      ),
    ),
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
            childGrade: () async {
              final id = deps.account.childId;
              for (final c in await deps.family.children()) {
                if (c.id == id) return (age: c.age, year: c.schoolYear);
              }
              return (age: null, year: null);
            },
            startInTown: q['start'] == 'town',
            tryCheck: q['sitecheck'],
            // two sittings, with a rest halfway, unless a length is
            // being tried out
            restHalfway: day == null,
            buyLand: true,
            firstDay: true,
            // the demo's mayor maker: today's look picker, after the welcome
            onPickLook: () => context.push(Paths.avatar),
            mayorFace: mayorFace,
            dayLength: day == null
                ? const Duration(minutes: ChildSettings.defaultTownMinutes)
                : Duration(seconds: day),
            // the grown-up's town time for this child (Settings), unless
            // a length is being tried out
            dayFor: day != null
                ? null
                : () async {
                    final s = await settingsNow();
                    final m = s == null
                        ? ChildSettings.defaultTownMinutes
                        : s.playMinutes;
                    // no limit: night never falls
                    return m == null
                        ? const Duration(days: 365)
                        : Duration(minutes: m);
                  },
            // Read aloud is the child's; in the town it is on until a
            // grown-up turns it off (Hard and Julia, 30 Dec: Bramble's
            // lines read themselves). The other two are this phone's.
            helpsFor: () async {
              final (s, p) = await (settingsNow(), phone.loadPrefs()).wait;
              return (
                readAloud: s == null || s.readAloudIsDefault || s.readAloud,
                biggerKeys: p.biggerPad,
                barPatterns: p.barPatterns,
              );
            },
            isHome: true,
            spec: TownSpec.fromFlags(deps.flags.on),
            // a child's own phone has a grown-up sign in; a grown-up's
            // goes to the passcode, and from there straight to the Family
            // area (its ✕ goes on to the other children)
            onHome: () => grownUps(context),
          ),
        );
      },
    ),
  ];
}
