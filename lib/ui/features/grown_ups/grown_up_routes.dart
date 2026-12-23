import 'package:go_router/go_router.dart';

import '../../../data/repositories/child_settings_repository.dart';
import '../../../data/repositories/grown_up_repository.dart';
import '../../../data/repositories/problem_report_repository.dart';
import '../../../data/repositories/recent_notes_repository.dart';
import '../../../data/repositories/report_email_repository.dart';
import '../../../data/repositories/setup_repository.dart';
import '../../../data/repositories/town_repository.dart';
import '../../../deps.dart';
import '../../../routing/paths.dart';
import '../../core/motion/screen_motion.dart';
import 'views/mayor_note_screen.dart';
import 'views/add_child_screen.dart';
import 'views/book_screen.dart';
import 'views/child_town_screen.dart';
import 'views/consent_screens.dart';
import 'views/edit_child_screen.dart';
import 'views/email_frequency_screen.dart';
import 'views/family_remove_screens.dart';
import 'views/family_screen.dart';
import 'views/forgot_passcode_screen.dart';
import 'views/grown_up_home_screen.dart';
import 'views/invite_screen.dart';
import 'views/learning_screen.dart';
import 'views/leave_screens.dart';
import 'views/month_screen.dart';
import 'views/new_code_screen.dart';
import 'views/notify_screen.dart';
import 'views/passcode_screen.dart';
import 'views/plan_screen.dart';
import 'views/recent_notes_screen.dart';
import 'views/remove_phone_screen.dart';
import 'views/report_problem_screen.dart';
import 'views/report_screen.dart';
import 'views/rights_screen.dart';
import 'views/settings_screen.dart';

/// The grown-up area behind the passcode (Figma 7 and 8, PHome, Rights,
/// AddChild, Notify, SignOut), and the screens with no Figma frame yet:
/// consent, removing grown-ups, invites and browsers, the child's learning
/// and their details.
List<RouteBase> grownUpRoutes(Deps deps) {
  final repo = GrownUpRepository(deps.client, deps.store);
  final family = deps.family;
  final email = ReportEmailRepository(deps.client);
  // read only from here: a grown-up looks at a town, never changes it
  final town = TownRepository(deps.client, deps.store);
  String child(GoRouterState s) => s.pathParameters['childId']!;
  return [
    GoRoute(
      path: Paths.grownUpsPass,
      builder: (_, s) => PasscodeScreen(
        account: deps.account,
        family: family,
        repo: repo,
        deviceLock: deps.deviceLock,
        to: s.uri.queryParameters['to'],
      ),
    ),
    GoRoute(
      path: Paths.forgotPasscode,
      builder: (_, _) =>
          ForgotPasscodeScreen(account: deps.account, repo: repo),
    ),
    GoRoute(
      path: Paths.grownUps,
      builder: (_, _) => GrownUpHomeScreen(
        account: deps.account,
        family: family,
        repo: repo,
        recentNotes: deps.flags.on('recent_notes_in_app'),
        town: deps.flags.on('build_loop') ? town : null,
      ),
    ),
    GoRoute(
      path: Paths.settings,
      builder: (_, _) => SettingsScreen(
        family: family,
        repo: repo,
        email: email,
        settings: ChildSettingsRepository(deps.client, deps.store),
        town: deps.flags.on('build_loop'),
      ),
    ),
    GoRoute(
      path: Paths.reportProblem,
      builder: (_, _) => ReportProblemScreen(
        reports: ProblemReportRepository(deps.client),
        family: family,
        // a case this phone drew is named by its story, never an id
        storyOf: (id) => switch (deps.pack.problems[id]) {
          final p? => (p.a.name, p.b.name),
          null => null,
        },
      ),
    ),
    GoRoute(
      path: Paths.emailFrequency,
      builder: (_, _) => EmailFrequencyScreen(email: email),
    ),
    GoRoute(
      path: Paths.family,
      builder: (_, _) => FamilyScreen(family: family, repo: repo),
    ),
    GoRoute(
      path: Paths.invite,
      builder: (_, _) => InviteScreen(repo: repo),
    ),
    GoRoute(
      path: Paths.newCode,
      builder: (_, _) => NewCodeScreen(family: family, repo: repo),
    ),
    GoRoute(
      path: Paths.phoneRemoved,
      builder: (_, _) => const PhoneRemovedScreen(),
    ),
    GoRoute(
      path: Paths.addChild,
      builder: (_, _) => AddChildScreen(family: family),
    ),
    GoRoute(
      path: Paths.rights,
      builder: (_, _) => RightsScreen(
        repo: repo,
        family: family,
        deletePath: Paths.deleteAccount,
      ),
    ),
    GoRoute(
      path: Paths.withdrawConsent,
      builder: (_, _) => WithdrawConsentScreen(family: family),
    ),
    GoRoute(
      path: Paths.agreeAgain,
      builder: (_, _) => AgreeAgainScreen(family: family),
    ),
    GoRoute(
      path: Paths.deleteAccount,
      builder: (_, _) => DeleteAccountScreen(
        account: deps.account,
        repo: repo,
        sessions: deps.sessions,
      ),
    ),
    GoRoute(
      path: Paths.notify,
      builder: (_, _) => NotifyScreen(family: family, repo: repo),
    ),
    GoRoute(
      path: Paths.signOut,
      builder: (_, _) => SignOutScreen(
        account: deps.account,
        repo: repo,
        sessions: deps.sessions,
      ),
    ),
    GoRoute(
      path: '/grown-ups/family/phones/:deviceId/remove',
      builder: (_, s) => RemovePhoneScreen(
        deviceId: s.pathParameters['deviceId']!,
        repo: repo,
      ),
    ),
    GoRoute(
      path: '/grown-ups/family/grown-ups/:memberId/remove',
      builder: (_, s) => RemoveGrownUpScreen(
        memberId: s.pathParameters['memberId']!,
        repo: repo,
      ),
    ),
    GoRoute(
      path: '/grown-ups/family/invites/:inviteId/cancel',
      builder: (_, s) => CancelInviteScreen(
        inviteId: s.pathParameters['inviteId']!,
        repo: repo,
      ),
    ),
    GoRoute(
      path: '/grown-ups/family/browsers/:browserId/remove',
      builder: (_, s) => RemoveBrowserScreen(
        browserId: s.pathParameters['browserId']!,
        repo: repo,
      ),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/learning',
      builder: (_, s) => LearningScreen(
        childId: child(s),
        family: family,
        repo: repo,
        town: deps.flags.on('build_loop') ? town : null,
      ),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/town',
      redirect: (_, _) => deps.flags.on('build_loop') ? null : Paths.grownUps,
      pageBuilder: (_, s) => MotionPage(
        key: s.pageKey,
        arrive: Arrive.fade,
        child: ChildTownScreen(childId: child(s), family: family, town: town),
      ),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/mayor-note',
      redirect: (_, _) => deps.flags.on('build_loop') ? null : Paths.grownUps,
      builder: (_, s) => MayorNoteScreen(
        childId: child(s),
        family: family,
        town: town,
        curriculumCodes: deps.flags.on('curriculum_codes'),
      ),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/edit',
      builder: (_, s) => EditChildScreen(
        childId: child(s),
        family: family,
        setup: SetupRepository(deps.client),
      ),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/book',
      builder: (_, s) =>
          BookScreen(childId: child(s), family: family, repo: repo),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/notes',
      builder: (_, s) => RecentNotesScreen(
        childId: child(s),
        family: family,
        notes: RecentNotesRepository(deps.client, repo),
      ),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/plan',
      builder: (_, s) =>
          PlanScreen(childId: child(s), family: family, repo: repo),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/report',
      builder: (_, s) =>
          ReportScreen(childId: child(s), family: family, repo: repo),
    ),
    GoRoute(
      path: '/grown-ups/children/:childId/month',
      builder: (_, s) =>
          MonthScreen(childId: child(s), family: family, repo: repo),
    ),
  ];
}
