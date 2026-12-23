import 'package:auramath/ui/features/build_loop/ui/sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Today in {town}" says each build once, with one "the".
void main() {
  testWidgets('the mayor\'s house is "the mayor\'s house", not "the the"', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SunsetSheet(
            built: const ['The mayor’s house', 'Pond'],
            tomorrow: 'A new family is coming.',
            onGoodnight: () {},
          ),
        ),
      ),
    );
    expect(
      find.textContaining('You built the mayor’s house and the pond!'),
      findsOneWidget,
    );
    expect(find.textContaining('the the'), findsNothing);
  });
}
