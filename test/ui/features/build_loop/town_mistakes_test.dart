import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_mistakes.dart';
import 'package:flutter_test/flutter_test.dart';

// QST-15: every family's mistake list (6.6.1), checked on every problem the
// town can serve.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());

  Iterable<Problem> every() sync* {
    for (final def in content.problems) {
      for (final band in def.bands.keys) {
        for (final set in def.band(band).sets) {
          yield Problem(def, band, set);
        }
      }
    }
  }

  test('every family the town serves has a list', () {
    final families = <String>{};
    for (final e in every()) {
      families.add(e.family);
      expect(mistakesFor(e), isNotEmpty, reason: e.family);
    }
    expect(families, isNotEmpty);
  });

  test('each mistake has a skill-map type, a plain name and its help', () {
    const types = {
      'operation_reversed',
      'keyword_strategy',
      'gave_known_amount',
      'difference_as_amount',
      'added_for_difference',
      'answered_wrong_question',
      'part_whole_swapped',
    };
    for (final e in every()) {
      for (final m in mistakesFor(e)) {
        expect(types, contains(m.type));
        expect(m.name, isNotEmpty);
        expect(m.help, isNotEmpty);
      }
    }
  });

  test('no help line says the answer', () {
    for (final e in every()) {
      for (final m in mistakesFor(e)) {
        expect(
          RegExp('\\b${e.answer}\\b').hasMatch(m.help),
          isFalse,
          reason: '${e.def.id} ${e.slots}: ${m.help}',
        );
      }
    }
  });

  test('a mistake\'s value is what the cards already offer for it', () {
    for (final e in every()) {
      final cards = modelFor(e).mistakes;
      for (final m in mistakesFor(e)) {
        if (m.value != e.answer) expect(cards, contains(m.value));
      }
    }
  });

  test('diagnose finds the mistake behind a wrong answer, and none for the '
      'answer', () {
    final e = every().firstWhere((p) => p.family == 'CMm');
    final m = mistakesFor(e).firstWhere((m) => m.type == 'gave_known_amount');
    expect(diagnose(e, m.value)?.type, 'gave_known_amount');
    expect(diagnose(e, e.answer), isNull);
  });
}
