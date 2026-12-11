import 'package:auramath/ui/features/lesson/view_models/answer_mode.dart';
import 'package:flutter_test/flutter_test.dart';

/// QST-11 (§6.7.1): bands A–B answer with cards (3 in A, 4 in B), bands
/// C–D with the number pad; the pad takes one more digit than the biggest
/// answer at the level. Pure logic; the card values (mistake list) and the
/// level max are injected.
void main() {
  test('mode by band: cards up to band B, the pad from band C', () {
    expect(answerModeForAge(6), AnswerMode.cards); // A
    expect(answerModeForAge(7), AnswerMode.cards); // B
    expect(answerModeForAge(8), AnswerMode.pad); // C
    expect(answerModeForAge(10), AnswerMode.pad); // D
    expect(answerModeForAge(null), AnswerMode.cards);
  });

  test('card count: 3 in band A, 4 in band B', () {
    expect(cardCountForAge(6), 3);
    expect(cardCountForAge(7), 4);
  });

  test('pad digit cap: one more than the biggest answer at the level', () {
    expect(padMaxDigits(99), 3); // two-digit max → 3
    expect(padMaxDigits(186), 4); // three-digit max → 4
    expect(padMaxDigits(1000), 5);
    expect(padMaxDigits(0), 2); // fallback
  });

  test('assembleCards: the answer plus mistakes, de-duped, band count', () {
    // band B (age 7): 4 cards — Ava's example shape (answer + 3 mistakes)
    final b = assembleCards(answer: 16, mistakes: [18, 52, 24, 99], age: 7);
    expect(b, [16, 18, 52, 24]);
    expect(b, hasLength(4));

    // band A (age 6): 3 cards
    final a = assembleCards(answer: 12, mistakes: [5, 17, 7], age: 6);
    expect(a, [12, 5, 17]);

    // a mistake equal to the answer is dropped
    final dedup = assembleCards(answer: 7, mistakes: [7, 5, 17], age: 6);
    expect(dedup, [7, 5, 17]);

    // no mistakes served yet: the answer alone (the content injection point)
    expect(assembleCards(answer: 7, mistakes: const [], age: 6), [7]);
  });

  test('minimum tap targets are the spec sizes', () {
    expect(cardMinCm, 2.0);
    expect(padKeyMinCm, 1.5);
  });
}
