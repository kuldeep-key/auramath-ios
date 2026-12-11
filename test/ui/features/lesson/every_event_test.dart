import 'dart:convert';
import 'dart:io';

import 'package:auramath/ui/features/lesson/view_models/lesson_view_model.dart';
import 'package:auramath/ui/features/lesson/view_models/sitting.dart';
import 'package:auramath_engine/auramath_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../data/helpers.dart' show expectContract;
import 'fakes.dart';

/// @DAT-03: a full problem produces an event for every interaction in
/// contracts/events.schema.json, and the moments around it (Y4, Home's
/// streak, the avatar picker) log theirs after its end. The few no one
/// problem can write are named, with why, so a new contract event fails
/// here until it's emitted or listed.
const notInOneProblem = {
  'placement_answered': 'the starting check, before the first case',
  'quick_sum_answered': 'Quick sums, and practice after a side lesson',
  'problem_left': 'leaving a case ends it',
  'easier_chosen': 'something easier switches the case',
  'self_rating_given': 'the self_rating flag, after a solved case',
  'worked_out': 'the how_worked_out flag, after a right answer (QST-06)',
  'method_checked': 'the method_check flag, after a right "I know it" (QST-12)',
  'prompt_offered': 'the server\'s decision (ai_decisions)',
  // D-54: the server writes these into the child's log, never a phone
  'badge_awarded': 'the server writes it (D-54)',
  'kept_mark_added': 'the server writes it (D-54)',
  'collectible_unlocked': 'the server writes it (D-54)',
  // D-60: outside a lesson, under the visit's id (visit_events_test)
  'badge_shown': 'the rewards screens, around the lesson',
  'badge_opened': 'the cabinet',
  'cabinet_opened': 'the cabinet',
  'celebration_shown': 'the rewards screens, around the lesson',
  'trail_opened': 'the trail',
};

void main() {
  test('a full problem emits every interaction event', () async {
    final policy = Policy.fromYaml(
      File('assets/spec/policy.yaml').readAsStringSync(),
    );
    final (sessions, db, _) = await memorySessions();
    var now = 1000;
    final vm =
        LessonViewModel(
            pack: samplePack().copyWith(
              questionButtons: policy.questionButtons,
              policyLines: policy.lines,
            ),
            problemId: 'lemon',
            sessionId: 's1',
            sessions: sessions,
            voice: FakeVoice(),
            openSession: sessions.open,
            sitting: Sitting(capMs: 30 * 60 * 1000),
            nowMs: () => now += 700,
            tickEvery: null,
          )
          ..childQuestions = true
          ..wordMeanings = true
          ..enableSteps({'number_sentence'});
    await vm.start();
    vm
      ..readQuestion()
      ..openWord('taller')
      ..closeWord();
    await vm.send(const Started());
    vm
      ..seeQuestion()
      ..closeQuestion()
      ..ask(vm.questions.first);
    // I know it, then back to drawing
    vm.openKnowIt();
    await vm.answer(256); // swapped digits: check again
    vm.closeKnowIt();
    await vm.send(const QuietFor(16000));
    vm.promptAnswered('still_there', 'still_thinking');
    await vm.send(const HintTaken());
    await vm.send(const BarADrawn());
    await vm.send(const BarBPlaced());
    await vm.send(const BarBSized(Relation.shorter));
    // the gap on the fig bar, taken back; again, and moved on
    await vm.send(const PieceDropped(Piece.gap, Target.barB));
    await vm.send(const Undo());
    await vm.send(const PieceDropped(Piece.gap, Target.barB));
    await vm.send(const PieceDropped(Piece.gap, Target.gapSlot));
    await vm.send(const PieceDropped(Piece.total, Target.totalSlot));
    await vm.send(const OpChosen(Op.subtract));
    vm.showEasierSentence();
    await vm.send(const NumberEntered(81)); // the take-away side lesson
    await vm.send(const SideLessonDone());
    await vm.send(const ShowMeHowTaken());
    vm.closeExample();
    await vm.paused();
    await vm.resumed();
    sessions.online.value = false;
    sessions.online.value = true;
    await vm.send(const NumberEntered(79));
    await vm.send(const NumberEntered(265));
    await vm.send(const SentenceEntered('D+box=A'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(vm.state.step, LessonStep.solved);
    // after the case: Y4's badge sent, Home's streak moment, a new avatar,
    // each after the lesson's end (they're shown outside it)
    // the child goes Home: the sitting's session ends there (REW-01)
    sessions.goesOnIn('test1234', 's1');
    await sessions.endSitting('test1234');
    expect(sessions.lastStop.value?.reason, 'finished');
    for (final e in const [
      SpecEvent('badge_shared', {'badge_id': 'tree', 'shared': true}),
      SpecEvent('streak_moment_shown', {'consecutive_days_band': '2'}),
      SpecEvent('avatar_chosen', {'avatar_id': 'key'}),
    ]) {
      await sessions.recordAfterLesson('test1234', e);
    }

    final events = await db.forSession('s1');
    expectContract(events);
    final schema =
        jsonDecode(
              File(
                'packages/auramath_engine/test/contract/events.schema.json',
              ).readAsStringSync(),
            )
            as Map<String, Object?>;
    final contract = ((schema[r'$defs']! as Map).keys).cast<String>().toSet();
    final emitted = events.map((e) => e.name).toSet();
    expect(
      contract.difference(emitted).difference(notInOneProblem.keys.toSet()),
      isEmpty,
      reason: 'contract events this problem never wrote',
    );
    // every ms_from_step_start is a time since its step began
    expect([
      for (final e in events)
        if (e.payload['ms_from_step_start'] case final int ms) ms,
    ], everyElement(isNonNegative));
    vm.dispose();
  });
}
