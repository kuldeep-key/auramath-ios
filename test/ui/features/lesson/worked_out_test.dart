import 'package:auramath/data/services/fake_api.dart';
import 'package:auramath/l10n/app_localizations.dart';
import 'package:auramath/ui/features/lesson/view_models/lesson_view_model.dart';
import 'package:auramath/ui/features/lesson/view_models/sitting.dart';
import 'package:auramath/ui/features/lesson/views/solved_view.dart';
import 'package:auramath_engine/auramath_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../data/helpers.dart' show expectContract;
import 'fakes.dart';

/// QST-06 (flag `how_worked_out`, E7, BT25): after a right answer, at most
/// once a session, the child may tap a method name. It never changes the
/// problem's credit; it goes to the parent note as `worked_out`.
void main() {
  const solve = <LessonInput>[
    Started(),
    BarADrawn(),
    BarBPlaced(),
    BarBSized(Relation.shorter),
    PieceDropped(Piece.gap, Target.gapSlot),
    PieceDropped(Piece.total, Target.totalSlot),
    OpChosen(Op.subtract),
    NumberEntered(79),
    NumberEntered(265),
  ];

  /// A solved lemon case. [sitting] is shared to test "once a session".
  Future<(LessonViewModel, FakeApi)> solved({
    bool flag = true,
    Sitting? sitting,
  }) async {
    final (sessions, _, api) = await memorySessions();
    final vm =
        LessonViewModel(
            pack: samplePack(),
            problemId: 'lemon',
            sessionId: 's1',
            sessions: sessions,
            voice: FakeVoice(),
            openSession: sessions.open,
            sitting: sitting ?? Sitting(capMs: 30 * 60 * 1000),
            tickEvery: null,
          )
          ..howWorkedOut = flag;
    for (final i in solve) {
      await vm.send(i);
    }
    await pumpEventQueue();
    return (vm, api);
  }

  List<String> names(FakeApi api) => [for (final e in api.received) e.name];

  test('flag off: no offer', () async {
    final (vm, _) = await solved(flag: false);
    expect(vm.offerWorkedOut, isFalse);
    vm.dispose();
  });

  test('a method is logged as worked_out and leaves credit unchanged', () async {
    final (plain, plainApi) = await solved();
    final before = names(plainApi);

    final (vm, api) = await solved();
    expect(vm.offerWorkedOut, isTrue);
    await vm.workedOut('made_ten');
    await pumpEventQueue();
    expect(vm.workedOutMethod, 'made_ten');
    expect(names(api).last, 'worked_out');
    expect(
      api.received.firstWhere((e) => e.name == 'worked_out').payload,
      {'problem_id': 'lemon', 'method': 'made_ten'},
    );
    // credit is whatever it was without the tap: the same events, bar the
    // one the tap adds.
    expect(names(api).where((n) => n != 'worked_out').toList(), before);
    final seqs = api.received.map((e) => e.seq).toList();
    expect(seqs, List.generate(seqs.length, (i) => i));
    expectContract(api.received);
    plain.dispose();
    vm.dispose();
  });

  test('a second tap changes nothing', () async {
    final (vm, api) = await solved();
    await vm.workedOut('counted_on');
    await vm.workedOut('made_ten');
    expect(vm.workedOutMethod, 'counted_on');
    expect(names(api).where((n) => n == 'worked_out'), hasLength(1));
    vm.dispose();
  });

  test('at most once a session: offered on the first case, not the next', () async {
    final sitting = Sitting(capMs: 30 * 60 * 1000);
    final (first, _) = await solved(sitting: sitting);
    expect(first.offerWorkedOut, isTrue);
    first.workedOutShown();
    final (second, _) = await solved(sitting: sitting);
    expect(second.offerWorkedOut, isFalse);
    first.dispose();
    second.dispose();
  });

  testWidgets('after "case cracked": the method names, a tap logs it and '
      'moves on; Skip logs nothing', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<(LessonViewModel, FakeApi, List<String>)> pump() async {
      final (vm, api) =
          await tester.runAsync(solved) ?? (throw StateError('no vm'));
      final finished = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: vm,
              builder: (_, _) => SolvedView(
                key: ValueKey(vm),
                vm: vm
                  ..showBadges = false
                  ..selfRating = false,
                onFinished: finished.add,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      return (vm, api, finished);
    }

    final (vm, api, finished) = await pump();
    addTearDown(vm.dispose);
    expect(find.text('How did you work it out?'), findsNothing,
        reason: 'Y2 first');
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('How did you work it out?'), findsOneWidget);
    for (final label in const [
      'I counted on',
      'I counted back',
      'I used a bond',
      'I made ten',
      'I used tens and ones',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text('I made ten'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(finished, isEmpty, reason: 'the tile presses in first');
    await tester.pump(const Duration(milliseconds: 60));
    expect(finished, [vm.nextProblemId]);
    await tester.runAsync(pumpEventQueue);
    expect(api.received.any((e) => e.name == 'worked_out'), isTrue);

    final (vm2, api2, finished2) = await pump();
    addTearDown(vm2.dispose);
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('workedOutSkip')));
    await tester.pump();
    expect(finished2, [vm2.nextProblemId]);
    await tester.runAsync(pumpEventQueue);
    expect(api2.received.any((e) => e.name == 'worked_out'), isFalse);
  });
}
