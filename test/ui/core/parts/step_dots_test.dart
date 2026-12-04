import 'package:auramath/ui/core/parts/step_dots.dart';
import 'package:auramath/ui/features/lesson/view_models/lesson_view_model.dart';
import 'package:auramath/ui/features/lesson/view_models/sitting.dart';
import 'package:auramath_engine/auramath_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/lesson/fakes.dart';

void main() {
  Future<void> dots(WidgetTester tester, int at) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: StepDots(count: 5, at: at)),
    ),
  );

  double width(WidgetTester tester, int i) =>
      tester.getSize(find.byKey(ValueKey('stepDot$i'))).width;

  testWidgets('REW-03: one dot a step, the current one wider', (tester) async {
    await dots(tester, 2);
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      expect(find.byKey(ValueKey('stepDot$i')), findsOneWidget);
    }
    expect(width(tester, 2), greaterThan(width(tester, 1)));
    expect(width(tester, 1), width(tester, 3));
  });

  testWidgets('dots only: no number on screen or for a screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await dots(tester, 2);
    expect(find.byType(Text), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\d')), findsNothing);
    semantics.dispose();
  });

  testWidgets('calm motion: the dot moves at once', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: Scaffold(body: StepDots(count: 5, at: 1))),
      ),
    );
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: Scaffold(body: StepDots(count: 5, at: 2))),
      ),
    );
    await tester.pump();
    expect(width(tester, 2), greaterThan(width(tester, 1)));
  });

  test('the lesson says where the child is in this case\'s steps', () async {
    final (sessions, _, _) = await memorySessions();
    final vm = LessonViewModel(
      pack: samplePack(),
      problemId: 'lemon',
      sessionId: 's1',
      sessions: sessions,
      voice: FakeVoice(),
      openSession: sessions.open,
      sitting: Sitting(capMs: 30 * 60 * 1000),
      tickEvery: null,
    );
    addTearDown(vm.dispose);
    await vm.start();
    expect(vm.stepAt, isNull, reason: 'the question comes before the steps');
    await vm.send(const Started());
    expect(vm.steps[vm.stepAt!], vm.state.step);
    final first = vm.stepAt!;
    await vm.send(const BarADrawn());
    expect(vm.stepAt, first + 1);
  });
}
