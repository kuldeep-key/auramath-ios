import 'package:auramath/ui/features/build_loop/data/spoken_math.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// QST-32: symbols, blanks and the unknown said in 6.5.4's words, never a
// symbol's name.

void main() {
  group('6.5.4, line by line', () {
    test('+ is "plus", = is "equals"', () {
      expect(spokenMath('4 + 3 = 7', 'B'), '4 plus 3 equals 7');
    });

    test('− is "take away" in bands A–B and "minus" in C–D', () {
      expect(spokenMath('10 − 3 = 7', 'A'), '10 take away 3 equals 7');
      expect(spokenMath('45 − 18 = 27', 'C'), '45 minus 18 equals 27');
    });

    test('one blank is "what number"', () {
      expect(spokenMath('7 + ___ = 10', 'B'), '7 plus what number equals 10?');
      expect(spokenMath('3 + 1 = □', 'D'), 'What is 3 plus 1?');
    });

    test('two blanks in a bond: "Which two numbers make ten?"', () {
      expect(spokenMath('___ + ___ = 10', 'A'), 'Which two numbers make 10?');
    });

    test('the answer asked at the end is "What is …?" (Julia, 30 Dec)', () {
      expect(spokenMath('45 − 18 = ?', 'C'), 'What is 45 minus 18?');
      expect(spokenMath('7 + 2 = ?', 'A'), 'What is 7 plus 2?');
    });

    test('never a symbol\'s name', () {
      for (final s in ['1 + 2 = ___', '9 − 4 = ?', '□ − 3 = 5']) {
        for (final band in ['A', 'D']) {
          final said = spokenMath(s, band);
          expect(said, isNot(matches(RegExp(r'[+−=?_□]\s'))), reason: said);
          for (final name in [
            'sign',
            'dash',
            'question mark',
            'underscore',
            'box',
          ]) {
            expect(said, isNot(contains(name)));
          }
        }
      }
    });
  });

  test('a line the voice reads: its symbols in words, the rest as it is', () {
    expect(
      spokenSymbols('3 + 1 = 4. The wall is 4 m.', 'A'),
      '3 plus 1 equals 4. The wall is 4 m.',
    );
    expect(
      spokenSymbols('Start at 9. Count back 4.', 'C'),
      'Start at 9. Count back 4.',
    );
    expect(spokenSymbols('9 − 4 = ___', 'A'), 'What is 9 take away 4?');
  });

  testWidgets('the screen reader reads the plate\'s sum and the unknown in '
      'words', (t) async {
    final content = (await t.runAsync(TownContent.load))!;
    final def = content.piecesOf('B01').first;
    final e = Problem(def, 'B', def.band('B').firstPlay);
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: BarPlate(view: HousePlate(e, null), compact: false),
        ),
      ),
    );
    final a = e.parts[0].value, b = e.parts[1].value;
    expect(find.bySemanticsLabel('What is $a plus $b?'), findsOneWidget);
    expect(find.bySemanticsLabel('the unknown'), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('___')), findsNothing);
    handle.dispose();
  });

  test('the town\'s voice says the words', () {
    final said = <String>[];
    final ui = TownUi()
      ..band = 'C'
      ..speaker = said.add;
    ui.say('12 − 5 = 7');
    expect(said, ['12 minus 5 equals 7']);
  });
}
