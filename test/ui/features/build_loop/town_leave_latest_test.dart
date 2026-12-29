import 'package:auramath/ui/core/parts/speak_button.dart';
import 'package:auramath/ui/features/build_loop/ui/town_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shot_helper.dart';

/// The people key on the town goes to the grown-ups by the screen's
/// latest onHome. The router can rebuild the page (a sign-in refreshed,
/// the account changed); an onHome kept from the first build holds a
/// context that is gone, and going from it broke the app on a phone
/// (29 Dec: "_dependents.isEmpty").
void main() {
  testWidgets('leaving the town uses the latest onHome, not the first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(loadNunito);
    final calls = <String>[];
    var which = 'first';
    late StateSetter rebuild;
    await tester.pumpWidget(
      ReadAloud(
        say: (_) {},
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(393, 852),
              padding: EdgeInsets.only(top: 50, bottom: 26),
            ),
            child: StatefulBuilder(
              builder: (context, set) {
                rebuild = set;
                final name = which;
                return TownScreen(
                  band: 'B',
                  startInTown: true,
                  isHome: true,
                  onHome: () => calls.add(name),
                );
              },
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    rebuild(() => which = 'latest');
    await tester.pump();
    final key = find.byKey(const ValueKey('town-family'));
    expect(key, findsOneWidget);
    await tester.tap(key.hitTestable());
    await tester.pump(const Duration(milliseconds: 300));
    expect(calls, ['latest']);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  });
}
