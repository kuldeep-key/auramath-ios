import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/practice_actions.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_skill.dart';
import 'package:flutter_test/flutter_test.dart';

// QST-28: "Which question fits this bar?" and "True or false?" on the
// town's finished models (bands C–D), and when a kind is secure.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());

  Iterable<Problem> cd() sync* {
    for (final def in content.problems) {
      for (final band in ['C', 'D']) {
        if (!def.bands.containsKey(band)) continue;
        for (final set in def.band(band).sets) {
          yield Problem(def, band, set);
        }
      }
    }
  }

  test('which question fits: the story\'s own question is the one right '
      'card, among three different ones', () {
    var made = 0;
    for (final e in cd()) {
      final qs = whichQuestion(e, modelFor(e), math.Random(1));
      if (qs == null) continue;
      made++;
      expect(qs, hasLength(3));
      expect(qs.where((q) => q.fits), hasLength(1));
      expect(e.text.endsWith(qs.firstWhere((q) => q.fits).text), isTrue);
      expect({for (final q in qs) q.text.toLowerCase()}, hasLength(3));
      for (final q in qs) {
        expect(q.text, isNot(contains(' more?')), reason: q.text);
        expect(q.text, isNot(contains(' less?')), reason: q.text);
      }
    }
    expect(made, greaterThan(100));
  });

  test('true or false: true says the answer, false says a mistake\'s '
      'value, never the answer; half and half', () {
    var trues = 0, falses = 0;
    final random = math.Random(7);
    for (final e in cd()) {
      final d = modelFor(e);
      for (var seed = 0; seed < 4; seed++) {
        final tf = trueOrFalse(e, d, random);
        if (tf == null) continue;
        expect(tf.parts, contains(tf.wrongPart));
        expect(tf.sentence, endsWith('True or false?'));
        final said = int.parse(
          RegExp(r'(\d+)').allMatches(tf.sentence).last[1]!,
        );
        if (tf.isTrue) {
          trues++;
          expect(said, e.answer);
        } else {
          falses++;
          expect(said, isNot(e.answer));
          expect(d.mistakes, contains(said));
        }
      }
    }
    expect(trues, greaterThan(0));
    expect(falses, greaterThan(0));
    expect((trues - falses).abs() / (trues + falses), lessThan(0.2));
  });

  test('secure: the last three right first time, over two days', () {
    final def = content.problems.first;
    final s = TownSkills('C');
    void play(String o, String day) =>
        s.record(def, s.next(def).band, outcome: o, hints: 0, day: day);
    play('clean', '2026-12-20');
    play('clean', '2026-12-20');
    play('clean', '2026-12-20');
    expect(s.secure(def), isFalse, reason: 'one day only');
    play('clean', '2026-12-21');
    expect(s.secure(def), isTrue);
    play('fixed', '2026-12-21');
    expect(s.secure(def), isFalse);
  });

  test('what changed: the same story and numbers, one word swapped, the '
      'unknown flipped between bigger and smaller', () {
    var made = 0, flippedBack = 0;
    for (final e in cd()) {
      final p = whatChangedOf(e);
      if (e.family != 'CMm' && e.family != 'CMl') {
        expect(p, isNull);
        continue;
      }
      if (p == null) {
        // only when the pair's answer wouldn't be positive
        expect(
          answerFor(e.family == 'CMm' ? 'CMl' : 'CMm', e.slots),
          lessThanOrEqualTo(0),
          reason: e.text,
        );
        continue;
      }
      made++;
      expect(p.family, e.family == 'CMm' ? 'CMl' : 'CMm');
      expect(p.slots, e.slots);
      expect(p.answer, greaterThan(0));
      expect(p.answer, isNot(e.answer));
      final a = e.text.split(' '), b = p.text.split(' ');
      expect(b, hasLength(a.length), reason: p.text);
      final diff = [
        for (var i = 0; i < a.length; i++)
          if (a[i] != b[i]) (a[i], b[i]),
      ];
      expect(diff, hasLength(1), reason: '${e.text}\n${p.text}');
      if (whatChangedOf(p)?.text == e.text) flippedBack++;
    }
    expect(made, greaterThan(20));
    expect(flippedBack, greaterThan(0));
  });
}
