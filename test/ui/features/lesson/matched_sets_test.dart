import 'package:auramath/ui/features/lesson/view_models/matched_sets.dart';
import 'package:auramath/ui/features/lesson/views/matched_sets_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// QST-31 (Q1): matched sets drawn from the problem's numbers — the counts,
/// one-to-one pairing, the circled extras, the count-match guard, and the
/// screen-reader description that never reveals the leftover count before
/// the child answers.
void main() {
  // Mia, band A, L1: 5 cups, 7 plates. How many more plates than cups?
  const m = MatchedSets(a: 5, b: 7);

  test('counts, pairing and extras come from the numbers', () {
    expect(m.paired, 5);
    expect(m.extras, 2);
    expect(m.extrasSide, 'b'); // the plates have the extras
    expect(const MatchedSets(a: 4, b: 4).extrasSide, 'none');
    expect(const MatchedSets(a: 7, b: 3).extrasSide, 'a');
  });

  test('count-match guard: a picture must draw exactly the numbers', () {
    expect(matchedSetsMatch(m, drawnA: 5, drawnB: 7), isTrue);
    expect(matchedSetsMatch(m, drawnA: 5, drawnB: 6), isFalse);
    expect(matchedSetsMatch(m, drawnA: 4, drawnB: 7), isFalse);
  });

  test('screen-reader description never reveals the count before answering', () {
    String d(MatchedStage s, {bool revealed = false}) => matchedSetsDescription(
      m,
      objA: 'cups',
      objB: 'plates',
      stage: s,
      revealed: revealed,
    );
    expect(d(MatchedStage.firstSet), '5 cups.');
    expect(d(MatchedStage.secondSet), '5 cups. 7 plates.');
    expect(
      d(MatchedStage.pairingLines),
      '5 cups. 7 plates. Each cup is paired with a plate.',
    );
    // before the answer: "Some", never the number 2
    final hidden = d(MatchedStage.extrasCircled);
    expect(hidden, contains('Some plates have no cup'));
    expect(hidden, isNot(contains('2')));
    // after the answer: the number
    expect(
      d(MatchedStage.extrasCircled, revealed: true),
      '5 cups. 7 plates. Each cup is paired with a plate. '
      '2 plates have no cup; they are circled.',
    );
  });

  Widget host(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  );

  testWidgets('build-up order: first set, then the second', (tester) async {
    await tester.pumpWidget(
      host(
        const MatchedSetsView(
          sets: m,
          glyphA: 'C',
          glyphB: 'P',
          stage: MatchedStage.firstSet,
        ),
      ),
    );
    expect(find.text('C'), findsNWidgets(5));
    expect(find.text('P'), findsNothing); // the second set not yet

    await tester.pumpWidget(
      host(
        const MatchedSetsView(
          sets: m,
          glyphA: 'C',
          glyphB: 'P',
          stage: MatchedStage.secondSet,
        ),
      ),
    );
    expect(find.text('C'), findsNWidgets(5));
    expect(find.text('P'), findsNWidgets(7)); // same size/spacing, drawn next
  });

  testWidgets('every object is drawn; the circle stage renders without error', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const MatchedSetsView(
          sets: m,
          glyphA: 'C',
          glyphB: 'P',
          stage: MatchedStage.extrasCircled,
          revealed: true,
        ),
      ),
    );
    expect(find.text('C'), findsNWidgets(5));
    expect(find.text('P'), findsNWidgets(7));
    expect(tester.takeException(), isNull);
  });
}
