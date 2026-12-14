import 'package:auramath/routing/paths.dart';
import 'package:auramath/ui/core/parts/code_boxes.dart';
import 'package:auramath/ui/features/grown_ups/views/passcode_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shots.dart';
import 'gu_fakes.dart';

void main() {
  Widget screen(Gu g, {String? to}) => PasscodeScreen(
    account: g.deps.account,
    family: g.deps.family,
    repo: g.repo,
    deviceLock: g.deps.deviceLock,
    to: to,
  );

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
    // a full code waits 250 ms before it is checked (bindCode)
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  void passcodeIs(Gu g, String code) =>
      g.server.routes['POST /api/family/passcode/check'] = (body) =>
          body['passcode'] == code
          ? (200, {'ok': true})
          : (403, {'error': "that passcode didn't match"});

  testWidgets('GPass at every size', (tester) async {
    final g = await Gu.make(tester);
    await shotAllSizes(tester, 'grown_ups_pass', screen(g));
    expect(find.text('Family area'), findsOneWidget);
    expect(find.text('Forgot passcode?'), findsOneWidget);
  });

  testWidgets('the right passcode unlocks and goes where it was asked', (
    tester,
  ) async {
    final g = await Gu.make(tester);
    passcodeIs(g, '1234');
    await tester.pumpWidget(shotApp(screen(g, to: Paths.family)));
    await tester.pumpAndSettle();
    await type(tester, '1234');
    expect(g.bodyOf('POST /api/family/passcode/check'), {'passcode': '1234'});
    expect(g.deps.account.grownUpsUnlocked, isTrue);
    expect(find.text('went to ${Paths.family}'), findsOneWidget);
  });

  testWidgets('back from the passcode leaves the Family area', (tester) async {
    final g = await Gu.make(tester);
    // the phone was handed over (a child chosen) and the area is locked:
    // the picker is behind this passcode too, so back is the child's Home
    await tester.runAsync(() => g.deps.account.chooseChild('child-1'));
    g.deps.account.lockGrownUps();
    await tester.pumpWidget(shotApp(screen(g, to: Paths.kids)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('went to ${Paths.home}'), findsOneWidget);
  });

  testWidgets('with no child chosen yet, back is the picker', (tester) async {
    final g = await Gu.make(tester);
    await tester.runAsync(() => g.deps.account.chooseChild(null));
    g.deps.account.lockGrownUps();
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('went to ${Paths.kids}'), findsOneWidget);
  });

  testWidgets('a wrong passcode clears and says so', (tester) async {
    final g = await Gu.make(tester);
    passcodeIs(g, '1234');
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    await type(tester, '9999');
    expect(find.text('That is not it. Try again.'), findsOneWidget);
    expect(g.deps.account.grownUpsUnlocked, isFalse);
    // the boxes shake (`.codebox.shake`) and clear
    final boxes = tester.widget<CodeBoxes>(find.byType(CodeBoxes));
    expect((boxes.shake, boxes.value), (1, ''));
  });

  testWidgets('too many tries shows the wait', (tester) async {
    final g = await Gu.make(tester);
    g.server.on('POST /api/family/passcode/check', {
      'error': 'too many tries',
    }, status: 429);
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    await type(tester, '1111');
    expect(find.textContaining('Too many tries.'), findsOneWidget);
  });

  testWidgets('Face ID first when the grown-up chose it', (tester) async {
    final g = await Gu.make(tester);
    await tester.runAsync(() => g.deps.account.setUseFaceId(true));
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    expect(g.deps.account.grownUpsUnlocked, isTrue);
    expect(find.text('went to ${Paths.grownUps}'), findsOneWidget);
  });

  testWidgets('with none set, choose one by typing it twice', (tester) async {
    final g = await Gu.make(tester);
    g.server
      ..on('GET /api/family/passcode', {
        'set': false,
        'length': 4,
        'lockedUntil': null,
      })
      ..on('PUT /api/family/passcode', null, status: 204);
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    expect(find.text('Lock the Family area'), findsOneWidget);
    await type(tester, '2468');
    expect(find.text('Type it once more to be sure.'), findsOneWidget);
    await type(tester, '2468');
    expect(g.bodyOf('PUT /api/family/passcode'), {'passcode': '2468'});
    expect(find.text('went to ${Paths.grownUps}'), findsOneWidget);
  });

  testWidgets('after forgot + a fresh sign-in the server resets it', (
    tester,
  ) async {
    final g = await Gu.make(tester);
    // asked with an older credential
    await tester.runAsync(() => g.repo.startPasscodeReset('old-token'));
    g.server.on('POST /api/family/passcode/reset', null, status: 204);
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    expect(find.text('Set a new passcode'), findsOneWidget);
    await type(tester, '1357');
    await type(tester, '1357');
    expect(g.bodyOf('POST /api/family/passcode/reset'), {'passcode': '1357'});
    expect(g.deps.account.grownUpsUnlocked, isTrue);
    expect(g.store.values['passcodeReset'], isNull);
  });

  testWidgets('a reset too long after signing in asks to sign in again', (
    tester,
  ) async {
    final g = await Gu.make(tester);
    await tester.runAsync(() => g.repo.startPasscodeReset('old-token'));
    g.server.on('POST /api/family/passcode/reset', {
      'error': 'sign in again to reset the passcode',
    }, status: 403);
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    await type(tester, '1357');
    await type(tester, '1357');
    expect(find.textContaining('Sign in again'), findsOneWidget);
    expect(g.deps.account.grownUpsUnlocked, isFalse);
  });

  testWidgets('Forgot passcode? opens ForgotPass', (tester) async {
    final g = await Gu.make(tester);
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot passcode?'));
    await tester.pumpAndSettle();
    expect(find.text('went to ${Paths.forgotPasscode}'), findsOneWidget);
  });

  testWidgets('a failed load says why and can retry', (tester) async {
    final g = await Gu.make(tester);
    g.server.on('GET /api/family/passcode', {'error': 'boom'}, status: 500);
    await tester.pumpWidget(shotApp(screen(g)));
    await tester.pumpAndSettle();
    expect(find.text('boom'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
