import 'package:auramath/data/repositories/progress_repository.dart';
import 'package:auramath/routing/paths.dart';
import 'package:auramath/ui/features/child_home/views/after_case_screen.dart';
import 'package:auramath/ui/core/parts/aura_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lesson/fakes.dart';
import 'helpers.dart';

void main() {
  final problems = samplePack().problems;

  AfterCase after({
    String solved = 'lemon',
    String next = 'shorter',
    String? sentBadge,
    bool streak = false,
    TrailStop? opened,
  }) => (
    solved: problems[solved],
    next: problems[next]!,
    sentBadge: sentBadge,
    streak: streak,
    opened: opened,
  );

  testWidgets('each moment fits every size', (tester) async {
    await shots(
      tester,
      'child_home_after_sent',
      AfterCaseScreen(after: after(sentBadge: 'tree')),
    );
    await shots(
      tester,
      'child_home_after_streak',
      AfterCaseScreen(after: after(streak: true)),
    );
    await shots(
      tester,
      'child_home_after_up',
      AfterCaseScreen(after: after(opened: TrailStop.trickyWords)),
    );
    await shots(
      tester,
      'child_home_after_closed',
      AfterCaseScreen(after: after()),
    );
    await shots(
      tester,
      'child_home_after_stop',
      AfterCaseScreen(after: after(), suggestStop: true),
    );
  });

  group('SES-01, PAR-05: a good place to stop', () {
    testWidgets('before it: Let\'s go is the big one, as today', (
      tester,
    ) async {
      await show(tester, AfterCaseScreen(after: after()));
      expect(find.text('Good place to stop, detective.'), findsNothing);
      expect(find.text("Let's go"), findsOneWidget);
      expect(find.text('One more case'), findsNothing);
    });

    testWidgets('after a few cases: the line, and two equal buttons', (
      tester,
    ) async {
      await show(tester, AfterCaseScreen(after: after(), suggestStop: true));
      expect(find.text('Good place to stop, detective.'), findsOneWidget);
      final done = find.byKey(const Key('doneForToday'));
      final more = find.byKey(const Key('nextCase'));
      expect(find.text('Done for today'), findsOneWidget);
      expect(find.text('One more case'), findsOneWidget);
      expect(find.text("Let's go"), findsNothing);
      expect(tester.getSize(done), tester.getSize(more));
      final colours = [
        for (final f in [done, more]) tester.widget<AuraButton>(f).color,
      ];
      expect(colours, [AuraButtonColor.white, AuraButtonColor.white]);
      // stopping is offered first
      expect(tester.getTopLeft(done).dy, lessThan(tester.getTopLeft(more).dy));
      await tapAndSettle(tester, done);
      expect(find.text('went to ${Paths.home}'), findsOneWidget);
    });

    testWidgets('One more case opens the next case', (tester) async {
      await show(tester, AfterCaseScreen(after: after(), suggestStop: true));
      await tapAndSettle(tester, find.text('One more case'));
      expect(find.textContaining('went to /lesson/shorter'), findsOneWidget);
    });
  });

  testWidgets('DAT-03: Y4 hands on the badge it sent, once; none without Y4', (
    tester,
  ) async {
    final shared = <String>[];
    await show(
      tester,
      AfterCaseScreen(
        after: after(sentBadge: 'tree'),
        onShared: shared.add,
      ),
    );
    await tester.pump();
    expect(shared, ['tree']);
    await show(tester, AfterCaseScreen(after: after(), onShared: shared.add));
    expect(shared, ['tree']);
  });

  testWidgets('Y4, Streak and Up come first, in that order, then X1', (
    tester,
  ) async {
    await show(
      tester,
      AfterCaseScreen(
        after: after(
          sentBadge: 'tree',
          streak: true,
          opened: TrailStop.trickyWords,
        ),
      ),
    );
    expect(find.text('My sash'), findsOneWidget);
    await tapAndSettle(tester, find.text('Next case'));
    expect(find.text('On a roll!'), findsOneWidget);
    await tapAndSettle(tester, find.text('Next'));
    expect(
      find.text('A new stop opened on your trail: Tricky word cases.'),
      findsOneWidget,
    );
    // the trail opens only from Home (JRN-03): no way in from here
    expect(find.text('See my trail'), findsNothing);
    await tapAndSettle(tester, find.text('Next'));
    expect(find.text('went to ${Paths.trail}'), findsNothing);
  });

  testWidgets('with nothing to add, X1 shows the next case at once', (
    tester,
  ) async {
    await show(tester, AfterCaseScreen(after: after()));
    expect(find.text('Ready for a trickier one?'), findsOneWidget);
    expect(find.text('Tree Word Problem'), findsOneWidget);
    expect(find.text('Same trees. Watch the words!'), findsOneWidget);
    expect(find.text('My sash'), findsNothing);
  });

  testWidgets('X1: a harder level of the same words is just trickier', (
    tester,
  ) async {
    await show(
      tester,
      AfterCaseScreen(
        after: after(solved: 'easier', next: 'lemon'),
      ),
    );
    expect(find.text('Ready for a trickier one?'), findsOneWidget);
    expect(find.text('Same trees. Watch the words!'), findsNothing);
  });

  testWidgets('X1 for a case at the same or an easier level', (tester) async {
    await show(tester, AfterCaseScreen(after: after(next: 'easier')));
    expect(find.text('Ready for a new case?'), findsOneWidget);
    expect(find.text('Same trees. Watch the words!'), findsNothing);
  });

  testWidgets("Let's go opens a fresh lesson on the next case", (tester) async {
    await show(tester, AfterCaseScreen(after: after()));
    await tapAndSettle(tester, find.text("Let's go"));
    expect(
      find.textContaining(
        RegExp('^went to ${Paths.lesson('shorter')}\\?s=[0-9a-f-]{36}\$'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Done for today and Y4 Home go home', (tester) async {
    await show(tester, AfterCaseScreen(after: after()));
    await tapAndSettle(tester, find.text('Done for today'));
    expect(find.text('went to ${Paths.home}'), findsOneWidget);

    await show(tester, AfterCaseScreen(after: after(sentBadge: 'tree')));
    await tapAndSettle(tester, find.text('Home'));
    expect(find.text('went to ${Paths.home}'), findsOneWidget);
  });
}
