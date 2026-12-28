import 'package:auramath/data/repositories/account_repository.dart';
import 'package:auramath/ui/features/setup/views/about_child_screen.dart';
import 'package:auramath/ui/features/setup/views/ready_screen.dart';
import 'package:auramath/ui/features/setup/views/welcome_screen.dart';
import 'package:auramath/ui/features/setup/views/setup_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shots.dart';
import 'setup_test_helpers.dart';

/// The town's setup in three steps (AUR-217): Welcome, About your child,
/// then consent and the email check as before, and the hand-off.
void main() {
  testWidgets('Welcome with the town: its words, and it opens setup', (
    tester,
  ) async {
    await show(tester, const WelcomeScreen(town: true));
    expect(find.text('Welcome to Auramath'), findsOneWidget);
    await tapAndWait(tester, find.text('Set up for my child'));
    expect(find.text('went to /setup/name'), findsOneWidget);
  });

  testWidgets('About your child: name, age and grade on one page; the age '
      'picks its usual grade; then consent', (tester) async {
    final draft = SetupDraft();
    await show(tester, AboutChildScreen(draft: draft));
    expect(find.text('About your child'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('about-name')), 'Milo');
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();
    // 8 → 3rd grade, flagged as usual
    expect(find.textContaining('3rd grade · usual'), findsOneWidget);
    await tapAndWait(tester, find.text('Continue'));
    expect(find.text('went to /setup/data'), findsOneWidget);
    expect(draft.name, 'Milo');
    expect(draft.age, 8);
    expect(draft.schoolYear, 'year_3');
    expect(draft.startingPoint, isNull);
    expect(draft.goal, isNull);
  });

  testWidgets('a grade chosen by hand stays when the age changes', (
    tester,
  ) async {
    final draft = SetupDraft();
    await show(tester, AboutChildScreen(draft: draft));
    await tester.enterText(find.byKey(const ValueKey('about-name')), 'Ava');
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('about-year-year_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    await tapAndWait(tester, find.text('Continue'));
    expect(draft.schoolYear, 'year_1');
  });

  testWidgets('About your child fits every size', (tester) async {
    await shotAllSizes(
      tester,
      'setup_about_child',
      AboutChildScreen(draft: SetupDraft()..age = 8),
    );
  });

  testWidgets('Ready with the town: pass the phone to your mayor', (
    tester,
  ) async {
    await precacheAssets(tester, [kidBoy]);
    await show(
      tester,
      const ReadyScreen(childId: 'c1', name: 'Milo', town: true),
    );
    expect(find.text('All set! Pass the phone to your mayor.'), findsOneWidget);
  });
}
