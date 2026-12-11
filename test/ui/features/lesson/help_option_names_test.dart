import 'package:flutter_test/flutter_test.dart';

import 'tutor_harness.dart';

/// QST-17 (flag `help_option_names`): Help me's options take Julia's
/// names — "Help me solve" (hints), "Help me draw" (the worked example)
/// and "Something easier". With the flag off the old names stay.
void main() {
  testWidgets('flag off: the options keep "A hint" and "Show me how"', (
    tester,
  ) async {
    final t = await pumpLesson(tester);
    await t.send(toSizeB);
    await t.tap(find.text('Help me'));
    expect(find.text('A hint'), findsOneWidget);
    expect(find.text('Show me how'), findsOneWidget);
    expect(find.text('Something easier'), findsOneWidget);
    expect(find.text('Help me solve'), findsNothing);
    expect(find.text('Help me draw'), findsNothing);
  });

  testWidgets('flag on: the options read "Help me solve", "Help me draw" '
      'and "Something easier"', (tester) async {
    final t = await pumpLesson(tester);
    t.vm.helpOptionNames = true;
    await t.send(toSizeB);
    await t.tap(find.text('Help me'));
    expect(find.text('Help me solve'), findsOneWidget);
    expect(find.text('Help me draw'), findsOneWidget);
    expect(find.text('Something easier'), findsOneWidget);
    expect(find.text('A hint'), findsNothing);
    expect(find.text('Show me how'), findsNothing);
  });
}
