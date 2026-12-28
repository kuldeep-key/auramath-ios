import 'package:auramath/ui/features/build_loop/data/story_rules.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:flutter_test/flutter_test.dart';

// QST-14: the wording rules (6.5.1) and units by band (6.5.2), checked in
// code.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the rules catch what they should', () {
    test('a good story passes', () {
      expect(
        storyProblems(
          'The fig tree has 79 blossoms. The lemon tree has 107 more. '
              'How many blossoms does the lemon tree have?',
          'C',
        ),
        isEmpty,
      );
    });

    test('the question last, and only there', () {
      expect(
        storyProblems('How tall is it? The tree is 4 cm tall.', 'B'),
        contains('the question is not the last sentence'),
      );
    });

    test('ask about the object, not the unit', () {
      expect(
        storyProblems('The rope is 9 cm long. How many cm is it?', 'B'),
        contains('asks about the unit, not the object'),
      );
    });

    test('one fact per sentence', () {
      expect(
        storyProblems('The cat is 3 cm and the dog is 5 cm. How tall?', 'B'),
        anyElement(startsWith('more than one fact')),
      );
    });

    test('no brand or character names; "renaming" for carrying', () {
      final p = storyProblems(
        'Sam builds 4 Lego towers. Carry the ten. How many towers?',
        'A',
      );
      expect(p, anyElement(contains('lego')));
      expect(p, anyElement(contains('"carry"')));
    });

    test('units by band', () {
      expect(
        storyProblems('A path is 4 m long. How long?', 'A'),
        contains('unit m in band A'),
      );
      // D-2026-12-24-07: no centimetres at any grade, metres from 2nd
      for (final band in ['A', 'B', 'C', 'D']) {
        expect(
          storyProblems('A path is 4 cm long. How long?', band),
          contains('unit cm in band $band'),
        );
      }
      expect(storyProblems('A path is 4 m long. How long?', 'B'), isEmpty);
      expect(storyProblems('A path is 4 m long. How long?', 'D'), isEmpty);
      expect(storyProblems('The wall is 4 blocks tall. How tall?', 'A'), isEmpty);
    });

    test('weights only of objects', () {
      expect(
        storyProblems('The dog weighs 5 kg. How heavy is it?', 'D'),
        anyElement(startsWith('a weight beside')),
      );
      expect(
        storyProblems('The bowl weighs 456 g. How heavy is it?', 'D'),
        isEmpty,
      );
    });
  });

  test('every town story: question last, about the object, no brand, '
      '"renaming", weights of objects only', () async {
    final content = await TownContent.load();
    const checked = [
      'the question is not the last sentence',
      'a question before the last sentence',
      'asks about the unit, not the object',
      'a brand or character name',
      'for carrying',
      'a weight beside',
      'unit ',
    ];
    var stories = 0;
    for (final def in content.problems) {
      for (final band in def.bands.keys) {
        for (final set in def.band(band).sets) {
          stories++;
          final e = Problem(def, band, set);
          final broken = storyProblems(
            e.text,
            band,
          ).where((p) => checked.any(p.contains));
          expect(broken, isEmpty, reason: '${def.id}/$band: ${e.text}');
        }
      }
    }
    expect(stories, greaterThan(1000));
    // Not asserted here, reported instead (23 Dec): 50 band A stories put
    // two facts in one sentence, a content change for Vishal and Julia.
  });
}
