import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/job_items.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'package:flutter_test/flutter_test.dart';

// Ashutosh's decisions D-2026-12-24-07 and -09 (points 6 and 8): the units
// the town's questions use, and no job with ×, ÷ or a fraction.

const _demoJobs = ['bakery', 'station', 'lane', 'market', 'queue', 'land'];
const _bands = ['A', 'B', 'C', 'D'];

/// Every job question either generator can serve, with where it came from.
Iterable<(String, JobQuestion)> _jobQuestions() sync* {
  for (final band in _bands) {
    for (var seed = 0; seed < 150; seed++) {
      for (final job in _demoJobs) {
        for (final q in demoJobRound(job, band, math.Random(seed))!) {
          yield ('demo $job $band seed $seed', q);
        }
      }
      for (final job in townJobs.where((j) => !j.build)) {
        for (final q in jobRound(job, band, math.Random(seed))) {
          yield ('own ${job.id} $band seed $seed', q);
        }
      }
    }
  }
}

String _words(JobQuestion q) => [q.text, q.hint, ...q.steps].join(' | ');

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

  test('no job question uses multiplication, division or a fraction', () {
    final banned = RegExp(
      r'[×÷*½¼¾⅓]|\d\s*/\s*\d|\btimes\b|groups? of|\bshare|\beach box\b|'
      r'\bin each\b|\bfraction|\bhalves\b|\bhalf of\b',
      caseSensitive: false,
    );
    var n = 0;
    for (final (where, q) in _jobQuestions()) {
      n++;
      final w = '$where: ${_words(q)}';
      expect(banned.hasMatch(_words(q)), isFalse, reason: w);
      expect(q.fmt, isNot(anyOf('X1', 'X2')), reason: w);
      expect(q.vis?.k, isNot(anyOf('array', 'share')), reason: w);
    }
    expect(n, greaterThan(5000));
  });

  test('no job question says meters in 1st grade, or centimetres at all', () {
    for (final (where, q) in _jobQuestions()) {
      final w = '$where: ${_words(q)}';
      expect(_cm.hasMatch(_words(q)), isFalse, reason: w);
      expect(q.vis?.s('unit'), isNot('cm'), reason: w);
      if (where.contains(' A ')) {
        expect(_metres.hasMatch(_words(q)), isFalse, reason: w);
      }
    }
  });
}
