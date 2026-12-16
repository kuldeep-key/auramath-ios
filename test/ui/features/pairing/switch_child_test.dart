import 'dart:async';

import 'package:auramath/app.dart';
import 'package:auramath/routing/paths.dart';
import 'package:auramath/ui/features/pairing/views/kids_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_harness.dart';

/// Frames and real time both (the outbox is a real database).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  // Choosing the other child asks the server for their look before their
  // first screen shows. The Family area locks as that screen comes up, and
  // the lock must not send the phone back to the passcode.
  for (final slow in [false, true]) {
    testWidgets('PRV-06: another child chosen opens their own screens '
        '(${slow ? 'slow' : 'quick'} network)', (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (deps, server) =
          await tester.runAsync(
            () => testDeps(stored: {...parentPhone, 'childId': 'c1'}),
          ) ??
          (throw StateError('no deps'));
      server
        ..on('GET /api/children', {
          'children': [
            {'id': 'c1', 'displayName': 'Mia'},
            {'id': 'c2', 'displayName': 'Leo'},
          ],
        })
        ..on('GET /api/children/c2/look', {
          'childId': 'c2',
          'world': 'detective',
          'avatarId': 'look_05',
          'tutorId': 'tutor_01',
          'needsFirstRun': ['look', 'tutor', 'meet'],
        });
      final answer = Completer<void>();
      if (slow) server.slow['GET /api/children/c2/look'] = answer.future;
      deps.account.unlockGrownUps();
      await tester.pumpWidget(AuraApp(deps: deps, initialLocation: Paths.kids));
      await _settle(tester);
      expect(find.byType(KidsScreen), findsOneWidget);

      await tester.tap(find.text('Leo'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (slow) answer.complete();
      await _settle(tester);

      expect(deps.account.childId, 'c2');
      expect(find.text('Enter your passcode.'), findsNothing);
      expect(find.byType(KidsScreen), findsNothing);
      // and the Family area is locked behind them all the same (ACC-07)
      expect(deps.account.grownUpsUnlocked, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 8));
    });
  }
}
