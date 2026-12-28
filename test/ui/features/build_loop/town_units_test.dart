import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:flutter_test/flutter_test.dart';

// Ashutosh's decisions D-2026-12-24-07 and -09 (points 6 and 8): the units
// the town's questions use, and no job with ×, ÷ or a fraction.

const _bands = ['A', 'B', 'C', 'D'];

final _metres = RegExp(r'\d\s*(m|meters?|metres?)\b|\bmeters?\b|\bmetres?\b');
final _cm = RegExp(r'\d\s*cm\b|centimet');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());

  Iterable<Problem> served(String band) sync* {
    for (final def in [
      ...content.problems,
      for (final c in content.crops) ...c.problems,
    ]) {
      final b = def.band(band);
      for (final set in [b.firstPlay, ...b.sets]) {
        yield Problem(def, band, set);
      }
    }
  }

  test('1st grade counts blocks: no building question says meters or m', () {
    for (final e in served('A')) {
      expect(e.unit, 'blocks', reason: e.def.id);
      expect(_metres.hasMatch(e.text), isFalse, reason: e.text);
      // never "1 blocks"
      expect(e.slots.values.every((v) => v >= 2), isTrue, reason: e.text);
    }
  });

  test('2nd to 4th grade count clay blocks in the mayor\'s house; 3rd and '
      '4th count things in every other building; no centimetres', () {
    for (final band in _bands) {
      for (final e in served(band)) {
        final w = '${e.def.id}/$band: ${e.text}';
        expect(_cm.hasMatch(e.text), isFalse, reason: w);
        expect(e.unit, isNot('cm'), reason: w);
        if (band == 'A') continue;
        if (e.def.build == 'B01') {
          expect(e.unit, 'blocks', reason: w);
          expect(e.counts, isTrue, reason: w);
        } else if (band == 'B') {
          expect(e.unit, 'm', reason: w);
        } else {
          expect(e.unit, isNot(anyOf('m', 'cm')), reason: w);
          expect(e.counts, isTrue, reason: w);
          expect(_metres.hasMatch(e.text), isFalse, reason: w);
        }
        if (e.counts) expect(e.text, contains(e.unit), reason: w);
      }
    }
  });

  test('a band that counts says "has", not "is … tall"', () {
    final e = served('C').firstWhere((e) => e.def.id == 'B01-P1');
    final d = modelFor(e);
    expect(e.text, 'The stone part has 264 blocks. The wood part has 187. '
        'How many blocks does the wall have in all?');
    expect(d.steps.last, 'The wall has 451 blocks.');
    expect(houseFrame(e), ('The wall has', 'blocks.'));
    final big = served('D').firstWhere((e) => e.def.id == 'B01-P1');
    expect(big.text, contains('2,465 blocks'));
  });
}
