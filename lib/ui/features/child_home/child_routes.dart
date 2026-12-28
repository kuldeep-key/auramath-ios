import 'dart:async';

import 'package:auramath_engine/auramath_engine.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/child_settings_repository.dart';
import '../../../data/repositories/account_repository.dart';
import '../../../data/repositories/casebook_repository.dart';
import '../../../data/repositories/celebration_repository.dart';
import '../../../data/repositories/look_repository.dart';
import '../../../data/repositories/partner_intro_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/rewards_repository.dart';
import '../../../data/models/lesson_event.dart';
import '../../../data/services/api.dart';
import '../../../deps.dart';
import '../../../routing/paths.dart';
import 'views/after_case_screen.dart';
import 'views/badge_screen.dart';
import 'views/badges_screen.dart';
import 'views/case_screen.dart';
import 'views/casebook_screen.dart';
import 'views/check_screen.dart';
import 'views/choose_today_screen.dart';
import 'views/home_moments.dart';
import 'views/home_screen.dart';
import 'views/journey_screens.dart';
import '../build_loop/ui/look_picker.dart';
import '../../core/parts/journey_art.dart';
import 'views/meet_partner_screen.dart';
import 'views/path_screen.dart';
import 'views/loaded.dart';
import 'views/trail_screen.dart';
import 'views/trail_top_screen.dart';
import 'views/voice_screens.dart';
import 'views/reward_moments.dart';
import 'views/welcome_back_screen.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/motion/celebration.dart';
import '../../core/theme/tokens.dart';
import '../../core/motion/screen_motion.dart';

/// The child's screens around the lesson (Home, Welcome back, badges, trail, after a case, sound and voice).
List<RouteBase> childRoutes(Deps deps) {
  final progress = ProgressRepository(
    pack: deps.pack,
    // only this child's cases: a shared phone holds several children's
    events: () async {
      final id = deps.account.childId;
      final ref = id == null ? null : childRefFor(id);
      return [
        for (final e in await deps.outbox.all())
          if (e.childRef == ref) e,
      ];
    },
    sessions: deps.sessions,
    family: deps.family,
    account: deps.account,
  );

  final rewards = RewardsRepository(deps.client);
  final casebook = CasebookRepository(deps.client);

  /// REW-15: the stories' pictures by object name, for the stickers.
  final pictures = {
    for (final p in deps.pack.problems.values)
      for (final item in [p.a, p.b]) item.name.toLowerCase(): item.pic,
  };

  /// REW-06: the level badges last served, by id, for the badge's own screen.
  final levelBadges = <String, BadgeInfo>{};
  BadgeInfo? badgeInfo(String? id) => deps.pack.badges[id] ?? levelBadges[id];
  final moments = HomeMomentsSource(rewards: rewards);
  final celebrations = CelebrationRepository(deps.store, deps.visits);

  /// REW-01: the session badge the server holds as not yet shown, read
  /// once per launch for each child.
  ServerBadge? pendingBadge;
  final pendingAsked = <String>{};
  Future<bool> pendingBadgeDue() async {
    final id = deps.account.childId;
    if (id == null || !pendingAsked.add(id)) return false;
    final p = (await rewards.read(id)).pendingSessionBadge;
    if (p == null) return false;
    // its session's badge shows here, not again on Home
    if (p.sessionId case final s?) moments.markShown(s);
    pendingBadge = p.badge;
    return true;
  }

  /// The Homes that have greeted the child (one greeting a visit).
  final greeted = <LocalKey>{};

  /// The child's world now; Detective until the server says.
  String worldNow() =>
      deps.looks.cached(deps.account.childId)?.world ??
      deps.journey.defaultWorld;

  /// The child's tutor now (TTR-01: the default until they choose; one
  /// switched off falls back to it).
  ({String id, String kind}) tutorNow() {
    final config = deps.journey;
    final id = deps.looks.cached(deps.account.childId)?.tutorId;
    final t =
        config.pickable.where((t) => t.id == id).firstOrNull ??
        config.tutorById(config.defaultTutor);
    return (
      id: t?.id ?? config.defaultTutor,
      kind: t?.kind ?? 'grown_up_teacher',
    );
  }

  /// The reward celebrations for the child learning now, in their world,
  /// with their look beside the session badge.
  RewardMoments momentsFor() {
    final id = deps.account.childId;
    final look = deps.looks.cached(id);
    return RewardMoments(
      celebrations: celebrations,
      config: deps.journey,
      childId: id,
      world: look?.world ?? deps.journey.defaultWorld,
      lookId: look?.avatarId ?? lookIdFor(progress.cachedAvatar),
      // the tutor cheers beside a badge (Y3, Habit, LandTrophy)
      tutorId: tutorNow().id,
      tutorKind: tutorNow().kind,
    );
  }

  /// Policy line [lineId] in the child's tutor's words: its slots filled
  /// from tutors.yaml and the world's skin, never with the child's name.
  /// Null when the pack doesn't serve [lineId] (a build families use gets
  /// approved lines only), so the screen shows its own words, not a blank.
  String? tutorLine(BuildContext context, String lineId, {String? tutorId}) {
    final raw = deps.pack.policyLines[lineId];
    if (raw == null || raw.trim().isEmpty) return null;
    final l = AppLocalizations.of(context)!;
    final unnamed = l.kidTutorPlaceholderName;
    final line = deps.journey.tutorLine(
      raw,
      tutorId: tutorId ?? tutorNow().id,
      world: worldNow(),
      unnamed: unnamed.substring(0, 1).toLowerCase() + unnamed.substring(1),
    );
    return line.isEmpty ? null : line;
  }

  /// Read-aloud is on for the child now (PAR-05): the flag, and the
  /// grown-up's switch as this phone last read it, else as the server
  /// says. Off when neither answers: off is its default since 20 Nov.
  Future<bool> readAloudOn() async {
    final id = deps.account.childId;
    if (id == null || !deps.flags.on('read_aloud')) return false;
    final repo = ChildSettingsRepository(deps.client, deps.store);
    final kept = await repo.cached(id);
    if (kept != null) return kept.readAloud;
    try {
      final s = await repo.load(id).timeout(_readAloudWait);
      return s.readAloud;
    } on Object {
      return false;
    }
  }

  /// The tutor speaks [text] outside a lesson (TTR-03): as it appears if
  /// read-aloud is on for the child, or when the child asks; in [voiceId]
  /// this once (a hello sample), else the child's own voice. Logged as
  /// `read_aloud_played` under the visit (D-60), the line's id only.
  Future<void> speak(
    String? text,
    String lineId, {
    required bool tapped,
    String? voiceId,
  }) async {
    if (text == null || text.isEmpty) return;
    if (!tapped && !await readAloudOn()) return;
    if (voiceId == null) {
      deps.voice.say(text);
    } else {
      deps.voice.sayIn(text, voiceId);
    }
    unawaited(
      deps.visits.record(deps.account.childId, [
        readAloudPlayed(
          target: 'line',
          trigger: tapped ? ReadTrigger.tap : ReadTrigger.auto,
          stoppedEarly: false,
          lineId: lineId,
        ),
      ]),
    );
  }

  /// JRN-01: the first-run step this child still has to answer, read once
  /// per launch for each child (GET look `needsFirstRun`): its screen, or
  /// null when first run is done. A step the journey skips (one world, or
  /// one tutor, enabled) is marked done without asking.
  final lookAsked = <String>{};
  Future<String?> firstRunAt() async {
    final id = deps.account.childId;
    if (id == null) return null;
    final look = lookAsked.add(id)
        ? await deps.looks.read(id, avatar: progress.cachedAvatar)
        : deps.looks.cached(id);
    for (final step in firstRunSteps) {
      if (!(look?.needsFirstRun.contains(step) ?? false)) continue;
      // with the town on, as the v5 demo: the grown-up hands the phone
      // straight to the town. No world, tutor or "Meet your tutor"; the
      // look is picked in the town, after Grandpa Bramble's welcome.
      if (deps.flags.on('build_loop')) {
        await deps.looks.stepDone(id, step);
        continue;
      }
      switch (step) {
        case 'world' when !deps.journey.pickWorld:
        case 'tutor' when !deps.journey.pickTutor:
          await deps.looks.stepDone(id, step);
        case 'world':
          return '${Paths.pickWorld}?first=1';
        case 'look':
          return '${Paths.avatar}?first=1';
        case 'tutor':
          return '${Paths.pickTutor}?first=1';
        case 'meet':
          return '${Paths.meetPartner}?first=1';
      }
    }
    return null;
  }

  /// A choice saved on a picker: in first run, its step is done and Home
  /// opens the next one; else back where the child came from.
  Future<void> chosen(BuildContext context, String step, bool first) async {
    final id = deps.account.childId;
    if (first && id != null) await deps.looks.stepDone(id, step);
    if (!context.mounted) return;
    if (first || !context.canPop()) {
      context.go(Paths.home);
    } else {
      context.pop();
    }
  }

  /// REW-11: the big badges that came with the case just solved (or waited
  /// from last session, `queued`), each once, one after another in the
  /// order the server sent them: what waited longest first, and from one
  /// case the smaller first (Ashutosh, daily catch-up 16 Nov).
  /// By child and badge: on a shared phone each child sees their own.
  final bigShown = <(String?, String)>{};
  Future<List<CelebrationSpec>> bigBadge(AppLocalizations l) async {
    // the case's last batch, and its answer, first
    await deps.sessions.syncNow();
    final child = deps.account.childId;
    final due = [
      for (final a in deps.sessions.awardsDue(child))
        if (bigShown.add((child, a.badgeId))) a,
    ];
    final r = momentsFor();
    // a passed level's peak moment names the land that opens next
    // (Figma section 15), from the server's path
    final id = deps.account.childId;
    final levels = due.any((a) => a.kind == 'skill_mastered') && id != null
        ? (await rewards.read(
            id,
          )).lands?.where((x) => x.current || !x.teaser).firstOrNull
        : null;
    PeakNext? peakOf(Award a) {
      final stops = levels?.stops;
      if (stops == null) return null;
      var i = stops.indexWhere((s) => s.stopId == a.badgeId);
      if (i < 0) i = stops.indexWhere((s) => s.name == a.name);
      if (i < 0) return null;
      final last = i == stops.length - 1;
      return (
        next: last ? null : stops[i + 1].name,
        last: last,
        path: levels!.name,
      );
    }

    return [for (final a in due) await r.bigBadge(a, l: l, peak: peakOf(a))];
  }

  /// The end of the session just stopped, in rules.yaml's order
  /// (`end_of_session_order`): the streak moment, then the session badge.
  Future<List<CelebrationSpec>> endOfSession(
    AppLocalizations l, {
    String? reminder,
  }) async {
    final m = await moments.next(
      lastStop: deps.sessions.lastStop.value,
      childId: deps.account.childId,
      replied: (id) => switch (deps.sessions.badgeFor(id)) {
        final b? => (id: b.badgeId, name: b.name, says: b.subtitle),
        null => null,
      },
      streakOn: deps.flags.on('streak_moment'),
      // DAT-03: logged after the child's last lesson
      onStreak: (m) => deps.sessions.recordAfterLesson(
        deps.account.childId,
        SpecEvent('streak_moment_shown', {
          'consecutive_days_band': m.band,
          if (m.coveredMissedDay) 'covered_missed_day': true,
        }),
      ),
    );
    final r = momentsFor();
    final badge = m.badge;
    return [
      for (final moment in deps.journey.endOfSessionOrder)
        if (moment == 'streak_moment' && m.streak)
          await r.streak(l)
        else if (moment == 'session_badge' && badge != null)
          await r.sessionBadge(
            (
              // none served yet: shown, not logged as a badge
              badgeId: badge.served?.id ?? '',
              kind: 'session',
              name:
                  badge.served?.name ??
                  HomeMomentCard.draftName(l, badge.reason),
              forWhat: null,
              draftName: badge.served == null,
              subtitle: badge.served?.says,
            ),
            l: l,
            reminder: reminder,
          ),
    ];
  }

  Widget named(Widget Function(String? name) screen) => FutureBuilder(
    initialData: progress.cachedName,
    future: progress.childName(),
    builder: (_, snap) => screen(snap.data),
  );

  // THE TOWN IS HOME (flag `build_loop`, 16 Dec). With the town on, the
  // child's home is the town itself: after setup, and every time the app
  // opens, they are in Sunny Meadow. The old Home (Keep going, My trail)
  // and the trail are switched off, not deleted: everything below is as it
  // was and comes back by itself with the flag off.
  //   - Home: goes straight on to the town (the redirect, and [_GoTown]
  //     for a flag that arrives after Home is already up).
  //   - Keep going and the old lesson: no way in from the town.
  //   - My trail, the trail top: go to the town.
  //   - Welcome back (it offers Keep going): skipped, and goes to the
  //     town if it is reached all the same.
  bool townIsHome() => deps.flags.on('build_loop');

  return [
    GoRoute(
      path: Paths.home,
      // REW-01: a badge waiting from a session that ended with the app
      // closed or offline, before anything else; then Welcome back (SES-07)
      // JRN-01: first, the first-run step still to answer
      redirect: (_, _) async {
        // REW-01: Home ends the sitting's session (one a sitting), so its
        // one badge is the one that shows; nothing when none is open
        await deps.sessions.endSitting(
          deps.account.childId,
          activeMs: deps.sitting.activeMs,
        );
        // a new sitting starts from Home: no "good place to stop" yet
        deps.sitting.casesDone = 0;
        final firstRun = await firstRunAt();
        if (firstRun != null) return firstRun;
        if (await pendingBadgeDue()) return Paths.badgeWaiting;
        // the town is home: no Home screen, and no Welcome back before it
        if (townIsHome()) return Paths.townHome;
        return await progress.welcomeBackDue() ? Paths.welcomeBack : null;
      },
      pageBuilder: (context, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.fade,
        child: named(
          (name) => Celebrate(
            // the end of the session, in rules.yaml's order: REW-05's
            // streak moment (behind streak_moment), then REW-01's badge of
            // the session that just stopped, whatever way it stopped
            load: () => endOfSession(
              AppLocalizations.of(context)!,
              // Y3: the tutor's AI reminder, once, at the session's end
              reminder: tutorLine(context, 'line.tutor.ai-reminder'),
            ),
            onShown: (spec, r) => momentsFor().shown(spec, r),
            child: ListenableBuilder(
              listenable: Listenable.merge([deps.flags, deps.looks]),
              // the flags came after Home was up: on to the town from here
              builder: (context, _) => townIsHome()
                  ? const _GoTown()
                  : HomeScreen(
                      // AVT-02, JRN-02: the look and the tutor, as they are now
                      lookId:
                          deps.looks.cached(deps.account.childId)?.avatarId ??
                          (progress.cachedAvatar == null
                              ? null
                              : lookIdFor(progress.cachedAvatar)),
                      world: worldNow(),
                      tutorId: tutorNow().id,
                      tutorKind: tutorNow().kind,
                      greeting: tutorLine(context, 'line.home.greeting'),
                      // spoken once as this Home opens, again on a tap
                      onGreet: ({required tapped}) {
                        if (!tapped && !greeted.add(s.pageKey)) return;
                        speak(
                          tutorLine(context, 'line.home.greeting'),
                          'line.home.greeting',
                          tapped: tapped,
                        );
                      },
                      name: name,
                      grownUps: deps.account.role == Role.device
                          ? Paths.signIn
                          : Paths.kids,
                      trail: deps.flags.on('trail'),
                      badges:
                          deps.flags.on('badge_cabinet') ||
                          deps.flags.on('mastery_badges'),
                      casebook: deps.flags.on('casebook'),
                      avatar: progress.cachedAvatar,
                      // Choose today first, with Quick sums on (LES-14)
                      play: deps.flags.on('quick_sums')
                          ? Paths.chooseToday
                          : Paths.lessonNext,
                      // the old way in to the town, a button on Home.
                      // Not shown any more: with the flag on, the town is
                      // home and this Home is never built
                      townPath: deps.flags.on('build_loop')
                          ? Paths.buildLoop
                          : null,
                    ),
            ),
          ),
        ),
      ),
    ),
    GoRoute(
      path: Paths.badgeWaiting,
      pageBuilder: (context, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.fade,
        child: Celebrate(
          hold: true,
          load: () async => [
            if (pendingBadge case final b?)
              await momentsFor().sessionBadge(
                b,
                queued: true,
                l: AppLocalizations.of(context)!,
                reminder: tutorLine(context, 'line.tutor.ai-reminder'),
              ),
          ],
          onShown: (spec, r) {
            pendingBadge = null;
            momentsFor().shown(spec, r);
          },
          child: const _GoHome(),
        ),
      ),
    ),
    GoRoute(
      path: Paths.welcomeBack,
      // the town is home: Welcome back offers Keep going, so it is not
      // shown (a flag that arrived after Home sent the child here)
      redirect: (_, _) => townIsHome() ? Paths.buildLoop : null,
      pageBuilder: (_, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.fade,
        child: named(
          (name) => WelcomeBackScreen(
            name: name,
            caseWaiting: progress.caseWaiting,
            figure: TutorFigure(
              tutorId: tutorNow().id,
              kind: tutorNow().kind,
              world: worldNow(),
              size: 180,
              state: TutorState.talking,
            ),
            chooseToday: deps.flags.on('quick_sums'),
          ),
        ),
      ),
    ),
    GoRoute(
      path: Paths.sound,
      pageBuilder: (_, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.rise,
        child: const SoundScreen(),
      ),
    ),
    GoRoute(
      path: Paths.noVoice,
      pageBuilder: (_, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.rise,
        child: const NoVoiceScreen(),
      ),
    ),
    GoRoute(
      path: Paths.badges,
      builder: (_, _) => Loaded(
        // REW-12: the server's cabinet, earned badges only (behind
        // badge_cabinet); a server before it: the case badges earned on
        // this phone, then the level badges it says were earned (REW-06)
        load: () async {
          final id = deps.account.childId;
          final read = id == null ? null : await rewards.read(id);
          final cabinet = read?.cabinet;
          levelBadges.clear();
          final List<String> earned;
          // REW-12: with the casebook on, a badge opens its case
          final cases = <String, String>{
            if (deps.flags.on('casebook'))
              for (final b in cabinet ?? const <CabinetBadge>[])
                b.badgeId: ?b.problemId,
          };
          if (cabinet != null) {
            levelBadges.addAll({
              for (final b in cabinet)
                b.badgeId: BadgeInfo(name: b.name, says: b.name),
            });
            earned = [for (final b in cabinet) b.badgeId];
          } else {
            final mine = await progress.earnedBadges();
            final levels = id == null
                ? const <ServedBadge>[]
                : await rewards.levelBadges(id);
            levelBadges.addAll({
              for (final b in levels)
                b.id: BadgeInfo(name: b.name, says: b.says ?? b.name),
            });
            earned = [
              ...mine,
              for (final b in levels)
                if (!mine.contains(b.id)) b.id,
            ];
          }
          // logged, never shown: how many it showed (REW-20)
          unawaited(deps.visits.record(id, [cabinetOpened(earned.length)]));
          return (
            earned: earned,
            world: read?.world ?? 'detective',
            cases: cases,
          );
        },
        builder: (c) => BadgesScreen(
          earned: c.earned,
          cases: c.cases,
          badges: {...deps.pack.badges, ...levelBadges},
          world: c.world,
          tutorId: tutorNow().id,
          tutorKind: tutorNow().kind,
          onOpen: (badge) => deps.visits.record(deps.account.childId, [
            badgeOpened(
              badge,
              from: BadgeOpenedFrom.cabinet,
              openedCase: c.cases.containsKey(badge) ? true : null,
            ),
          ]),
        ),
      ),
    ),
    GoRoute(
      path: '/badges/:badgeId',
      redirect: (_, state) => badgeInfo(state.pathParameters['badgeId']) != null
          ? null
          : Paths.badges,
      pageBuilder: (_, state) {
        final id = state.pathParameters['badgeId']!;
        return MotionPage(
          key: state.pageKey,
          arrive: Arrive.zoom,
          child: BadgeScreen(id: id, badge: badgeInfo(id)!, world: worldNow()),
        );
      },
    ),
    GoRoute(
      path: Paths.trail,
      // the town is home: the trail is switched off
      redirect: (_, _) => townIsHome() ? Paths.buildLoop : null,
      builder: (_, _) => Loaded(
        // REW-04: the server's trail (every phone the same), else this
        // phone's
        // phone's. From v0.5.4 it is drawn as a path (JRN-03); opening it
        // logs trail_opened (D-60: under the visit)
        load: () async {
          final id = deps.account.childId;
          unawaited(deps.visits.record(id, const [trailOpened]));
          final read = id == null ? null : await rewards.read(id);
          return (
            local: await progress.trail(),
            served: id == null ? null : await rewards.trail(id),
            lands: read?.lands,
            world: read?.world ?? deps.journey.defaultWorld,
          );
        },
        builder: (t) => switch (t.lands) {
          final lands? when lands.isNotEmpty => named(
            (name) => PathScreen(
              lands: lands,
              world: t.world,
              childName: name,
              lookId:
                  deps.looks.cached(deps.account.childId)?.avatarId ??
                  lookIdFor(progress.cachedAvatar),
            ),
          ),
          _ when t.served?.atTop ?? t.local.atTop => const TrailTopScreen(),
          _ => TrailScreen(here: t.local.here, served: t.served),
        },
      ),
    ),
    GoRoute(
      path: Paths.trailTop,
      redirect: (_, _) => townIsHome() ? Paths.buildLoop : null,
      builder: (_, _) => const TrailTopScreen(),
    ),
    GoRoute(
      path: Paths.casebook,
      // REW-15: behind the casebook switch; Home has no tile while it's off
      redirect: (_, _) => deps.flags.on('casebook') ? null : Paths.home,
      builder: (_, _) => Loaded(
        load: () async {
          final id = deps.account.childId;
          if (id == null) {
            return (world: 'detective', days: const <CasebookDay>[]);
          }
          return casebook.days(id);
        },
        // days null: the server's casebook is off, though this phone's
        // switch is on; Home, not an empty casebook that never fills
        builder: (c) => switch (c.days) {
          null => const _GoHome(),
          final days => CasebookScreen(
            days: days,
            today: DateTime.now(),
            pictures: pictures,
            world: c.world,
            tutorId: tutorNow().id,
            tutorKind: tutorNow().kind,
          ),
        },
      ),
    ),
    GoRoute(
      path: '/casebook/cases/:problemId',
      // with the casebook off, a badge shows alone (REW-12)
      redirect: (_, state) {
        if (deps.flags.on('casebook')) return null;
        final badge = state.uri.queryParameters['badge'];
        return badge == null ? Paths.home : Paths.badge(badge);
      },
      pageBuilder: (_, state) {
        final problemId = state.pathParameters['problemId']!;
        final badge = state.uri.queryParameters['badge'];
        return MotionPage(
          key: state.pageKey,
          arrive: Arrive.zoom,
          child: Loaded(
            load: () async {
              final id = deps.account.childId;
              return id == null ? null : await casebook.caseOf(id, problemId);
            },
            builder: (view) => switch (view) {
              final v? => CaseScreen(
                view: v,
                pictures: pictures,
                world: worldNow(),
              ),
              // not in this casebook (404): the badge alone, or the casebook
              _ when badge != null && badgeInfo(badge) != null => BadgeScreen(
                id: badge,
                badge: badgeInfo(badge)!,
                world: worldNow(),
              ),
              _ => const _GoHome(to: Paths.casebook),
            },
          ),
        );
      },
    ),
    GoRoute(
      path: Paths.avatar,
      pageBuilder: (context, s) {
        final first = s.uri.queryParameters['first'] == '1';
        final l = AppLocalizations.of(context)!;
        // In the town the look is the mayor's, picked on the farm valley
        // kit's "mayor-picker"; elsewhere on the journey's picker
        Widget pickLook({
          required String? current,
          required List<Choice> choices,
          required String? Function(Exception) failedText,
          required Future<void> Function(String) onChoose,
        }) => deps.flags.on('build_loop')
            ? FarmLookPicker(
                prompt: 'Every mayor looks different. Which one is you?',
                current: current,
                choices: choices,
                chooseLabel: l.kidThisIsMe,
                surpriseLabel: l.kidSurpriseMe,
                onBack: first ? null : () => context.pop(),
                failedText: (e) => failedText(e) ?? l.kidSaveFailed,
                onChoose: onChoose,
              )
            : JourneyPicker(
                prompt: deps.pack.policyLines['line.pick.look'] ?? l.kidMyLook,
                firstRun: first,
                surprise: true,
                chooseLabel: l.kidThisIsMe,
                current: current,
                choices: choices,
                failedText: failedText,
                onChoose: onChoose,
              );
        return MotionPage(
          key: s.pageKey,
          arrive: Arrive.rise,
          // ACC-12, AVT-01: the eight looks and Surprise me, in first run
          // and on the Me screen; never labelled or sorted by gender
          child: pickLook(
            current:
                deps.looks.cached(deps.account.childId)?.avatarId ??
                (progress.cachedAvatar == null
                    ? null
                    : lookIdFor(progress.cachedAvatar)),
            choices: lookChoices(l, deps.journey, worldNow()),
            // BE-20's 403: this phone may not set it; a grown-up does
            failedText: (e) => e is ApiException && e.status == 403
                ? l.kidPickAvatarAskGrownUp
                : null,
            onChoose: (look) async {
              final id = deps.account.childId;
              if (id == null) return;
              try {
                await deps.looks.save(id, avatarId: look);
              } on ApiException catch (e) {
                if (e.status != 404) rethrow;
                // a server before looks: the avatar route, which takes
                // look ids too (contract 4); a grown-up's phone edits the
                // child as ever
                if (deps.account.role == Role.device) {
                  await deps.family.setAvatar(id, look);
                } else {
                  await deps.family.editChild(id, {'avatar': look});
                }
              }
              progress.avatarPicked(look);
              // DAT-03, ACC-12
              await deps.sessions.recordAfterLesson(
                id,
                SpecEvent('avatar_chosen', {'avatar_id': look}),
              );
              if (context.mounted) await chosen(context, 'look', first);
            },
          ),
        );
      },
    ),
    GoRoute(
      path: Paths.me,
      pageBuilder: (context, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.rise,
        child: named(
          (name) => ListenableBuilder(
            listenable: deps.looks,
            builder: (_, _) => MeScreen(
              name: name,
              lookId:
                  deps.looks.cached(deps.account.childId)?.avatarId ??
                  lookIdFor(progress.cachedAvatar),
              tutorId: tutorNow().id,
              tutorKind: tutorNow().kind,
              world: worldNow(),
              // JRN-02: My world only with the worlds switch on and two or
              // more worlds enabled
              showWorld: deps.flags.on('worlds') && deps.journey.pickWorld,
            ),
          ),
        ),
      ),
    ),
    GoRoute(
      path: Paths.pickTutor,
      pageBuilder: (context, s) {
        final first = s.uri.queryParameters['first'] == '1';
        final l = AppLocalizations.of(context)!;
        return MotionPage(
          key: s.pageKey,
          arrive: Arrive.rise,
          // TTR-01, TTR-06: the enabled tutors, each saying hello in its
          // own voice, and Surprise me
          child: JourneyPicker(
            prompt: deps.pack.policyLines['line.pick.tutor'] ?? l.kidMyTutor,
            firstRun: first,
            surprise: true,
            aspect: 0.8,
            chooseLabel: l.kidThisIsMyTutor,
            current: first ? null : tutorNow().id,
            choices: tutorChoices(l, deps.journey, worldNow()),
            onHear: (tutor) => speak(
              tutorLine(context, 'line.tutor.hello', tutorId: tutor),
              'line.tutor.hello',
              tapped: true,
              voiceId: deps.journey.voiceFor(tutor),
            ),
            onChoose: (tutor) async {
              final id = deps.account.childId;
              if (id == null) return;
              // a new tutor starts with its own default voice
              await deps.looks.save(id, tutorId: tutor);
              if (context.mounted) await chosen(context, 'tutor', first);
            },
          ),
        );
      },
    ),
    GoRoute(
      path: Paths.pickVoice,
      pageBuilder: (context, s) {
        final l = AppLocalizations.of(context)!;
        return MotionPage(
          key: s.pageKey,
          arrive: Arrive.rise,
          // TTR-06: any enabled voice for the tutor, each heard first
          child: JourneyPicker(
            prompt: l.kidMyVoice,
            current:
                deps.looks.cached(deps.account.childId)?.voiceId ??
                deps.journey.voiceFor(tutorNow().id),
            choices: voiceChoices(l, deps.journey),
            onHear: (voice) => speak(
              tutorLine(context, 'line.tutor.hello'),
              'line.tutor.hello',
              tapped: true,
              voiceId: voice,
            ),
            onChoose: (voice) async {
              final id = deps.account.childId;
              if (id == null) return;
              await deps.looks.save(id, voiceId: voice);
              if (context.mounted) await chosen(context, 'voice', false);
            },
          ),
        );
      },
    ),
    GoRoute(
      path: Paths.pickWorld,
      pageBuilder: (context, s) {
        final first = s.uri.queryParameters['first'] == '1';
        final l = AppLocalizations.of(context)!;
        return MotionPage(
          key: s.pageKey,
          arrive: Arrive.rise,
          // REW-22: the enabled worlds, then greyed Coming soon tiles with
          // no names; a change applies from the next session (REW-17)
          child: JourneyPicker(
            prompt: deps.pack.policyLines['line.pick.world'] ?? l.kidMyWorld,
            firstRun: first,
            current: worldNow(),
            choices: worldChoices(deps.journey),
            disabled: deps.journey.comingSoonWorlds,
            chooseLabel: l.kidLetsGo,
            disabledLabel: l.kidComingSoon,
            onChoose: (world) async {
              final id = deps.account.childId;
              if (id == null) return;
              await deps.looks.save(id, world: world);
              if (context.mounted) await chosen(context, 'world', first);
            },
          ),
        );
      },
    ),
    GoRoute(path: Paths.check, builder: (_, _) => const CheckScreen()),
    GoRoute(
      path: Paths.chooseToday,
      redirect: (_, _) async {
        if (!deps.flags.on('quick_sums')) return Paths.lessonNext;
        // SES-01: none of the child's time is left today (on any family
        // phone): the lesson says "That's today's time!" instead of
        // offering a choice that can't open
        final childId = deps.account.childId;
        if (childId == null) return null;
        // a slow server doesn't hold the tap: the lesson's start asks
        // again and says time's up itself
        final today = await ChildSettingsRepository(
          deps.client,
          deps.store,
        ).today(childId).timeout(_todayWait, onTimeout: () => null);
        return today?.timesUp == true ? Paths.lessonNext : null;
      },
      pageBuilder: (_, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.fade,
        // the selector's suggestion from the last session opened (LES-14)
        child: ChooseTodayScreen(
          suggestQuickSums: suggestsQuickSums(deps.sessions.lastSuggestion),
        ),
      ),
    ),
    GoRoute(
      path: Paths.meetPartner,
      builder: (context, s) {
        final first = s.uri.queryParameters['first'] == '1';
        final tutor = tutorNow();
        // AI-07, TTR-01: the child's tutor introduces itself
        // (line.tutor.intro), its name from tutors.yaml and the child's
        // role from the world; never the child's name (NFR-08)
        final intro = tutorLine(context, 'line.tutor.intro');
        return MeetPartnerScreen(
          served: intro == null
              ? PartnerIntroRepository.lines(deps.pack.policyLines, const [])
              : [intro],
          // AI-07: the "I'm an AI" line always plays, even with the
          // child's mute or the grown-up's read-aloud off
          readAloud: true,
          figure: TutorFigure(
            tutorId: tutor.id,
            kind: tutor.kind,
            world: worldNow(),
            size: 190,
            state: TutorState.talking,
          ),
          onSay: (text, {required tapped}) => speak(
            text,
            intro == null ? 'line.intro.hello' : 'line.tutor.intro',
            tapped: true,
          ),
          onStart: () async {
            await PartnerIntroRepository(
              deps.store,
            ).markMet(deps.account.childId);
            if (!context.mounted) return;
            // JRN-01: first run goes on to Home; before a lesson, the lesson
            if (first) {
              await chosen(context, 'meet', true);
            } else {
              context.go(Paths.lessonNext);
            }
          },
        );
      },
    ),
    GoRoute(
      path: Paths.afterCase,
      redirect: (_, state) =>
          deps.pack.problems.containsKey(state.uri.queryParameters['next'])
          ? null
          : Paths.home,
      pageBuilder: (context, state) => MotionPage(
        key: state.pageKey,
        arrive: Arrive.zoom,
        child: Loaded(
          key: ValueKey(state.uri.toString()),
          load: () => progress.afterCase(
            state.uri.queryParameters['next']!,
            // a signed-in family whose last send reached the server
            familyHears:
                deps.account.role != Role.none && deps.sessions.online.value,
          ),
          // each moment behind its flag: Y4 report_delivery, Streak
          // three_in_a_row, Up trail
          builder: (a) => Celebrate(
            // REW-11: after the case-solved moment (the lesson's own), the
            // big badges due at this case, one after another; then
            // Y4, Streak and Up ("Try a new skill"), then the next case
            hold: true,
            load: () => bigBadge(AppLocalizations.of(context)!),
            onShown: (spec, r) => momentsFor().shown(spec, r),
            child: AfterCaseScreen(
              after: (
                solved: a.solved,
                next: a.next,
                sentBadge: deps.flags.on('report_delivery')
                    ? a.sentBadge
                    : null,
                streak: deps.flags.on('three_in_a_row') && a.streak,
                opened: deps.flags.on('trail') ? a.opened : null,
              ),
              // SES-01: after a few cases, a good place to stop
              suggestStop: deps.sitting.goodPlaceToStop,
              // DAT-03: Y4 says the badge went to the grown-up
              onShared: (badge) => deps.sessions.recordAfterLesson(
                deps.account.childId,
                SpecEvent('badge_shared', {'badge_id': badge, 'shared': true}),
              ),
            ),
          ),
        ),
      ),
    ),
  ];
}

/// Home, once a waiting badge has shown.
/// Home with the town on: straight on to the town, over the town's own
/// sky, so nothing of the old Home is seen on the way.
class _GoTown extends StatefulWidget {
  const _GoTown();

  @override
  State<_GoTown> createState() => _GoTownState();
}

class _GoTownState extends State<_GoTown> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(Paths.buildLoop);
    });
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFFAED4DC), child: SizedBox.expand());
}

class _GoHome extends StatefulWidget {
  const _GoHome({this.to = Paths.home});

  final String to;

  @override
  State<_GoHome> createState() => _GoHomeState();
}

class _GoHomeState extends State<_GoHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go(widget.to);
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Material(color: AuraColors.blue, child: SizedBox.expand());
}

/// How long Choose today waits to hear whether any of the day is left.
const _todayWait = Duration(seconds: 3);

/// How long a line said as a screen opens waits to hear whether
/// read-aloud is on, when this phone has never read the child's settings.
const _readAloudWait = Duration(seconds: 2);
