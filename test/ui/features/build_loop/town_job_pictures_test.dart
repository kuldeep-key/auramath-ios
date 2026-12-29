import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:auramath/ui/features/build_loop/data/job_items.dart';
import 'package:auramath/ui/features/build_loop/data/job_vis.dart';
import 'package:auramath/ui/features/build_loop/data/puzzle_items.dart';
import 'package:auramath/ui/features/build_loop/ui/job_pictures.dart';

// QST-10 / QST-31: every job picture draws at phone and wide widths with no
// overflow, carries its spoken label, and shows `?` where the demo would.

const _cases = <String, (JobVis, String, String?)>{
  'bond': (
    JobVis('bond', {
      'whole': 9,
      'parts': [4, null],
    }),
    'number bond',
    '?',
  ),
  'frame': (JobVis('frame', {'a': 6, 'b': 0, 'total': 10}), 'ten frame', null),
  'frames': (
    JobVis('frame', {'a': 14, 'b': 9, 'total': 30}),
    '3 ten frames',
    null,
  ),
  'objects': (
    JobVis('objects', {
      'emoji': 'x',
      'groups': [4, 3],
      'cross': 2,
    }),
    'objects',
    null,
  ),
  'pv': (
    JobVis('pv', {'hundreds': 3, 'tens': 4, 'ones': 7}),
    'place value blocks',
    null,
  ),
  'seq': (
    JobVis('seq', {
      'icon': 'h',
      'items': [5, 6, null, 8],
    }),
    'number pattern',
    '?',
  ),
  'column': (
    JobVis('column', {'a': 47, 'b': 38, 'op': '+'}),
    'column sum',
    '?',
  ),
  // the bakery and land F16 sums use thousands (1240–4880); band D tops
  // out at 10,000, so five digits must draw too
  'column thousands': (
    JobVis('column', {'a': 4880, 'b': 3870, 'op': '+'}),
    'column sum',
    '?',
  ),
  'column ten thousands': (
    JobVis('column', {'a': 10000, 'b': 2400, 'op': '−'}),
    'column sum',
    '?',
  ),
  'bars': (
    JobVis('bars', {
      'rows': [
        {'label': 'buns', 'value': null, 'len': 12},
        {'label': 'cakes', 'value': 7},
      ],
      'total': null,
    }),
    'bar model',
    '?',
  ),
  'word': (JobVis('word', {'text': 'forty-two'}), 'number in words', null),
  'chain': (
    JobVis('chain', {
      'lines': ['5 + 3 = 8', '8 + 2 = 10'],
    }),
    'number sentences',
    null,
  ),
  'array': (
    JobVis('array', {'rows': 3, 'cols': 4, 'emoji': 'x'}),
    'array of rows and columns',
    null,
  ),
  'share': (
    JobVis('share', {'total': 24, 'groups': 6, 'emoji': 'x'}),
    'things to share out',
    '?',
  ),
  'queue': (
    JobVis('queue', {
      'names': ['Ana', 'Bo', 'Cy', 'Di'],
      'gone': 1,
      'mark': 2,
    }),
    'line of people',
    null,
  ),
  'towers': (
    JobVis('towers', {
      'items': [
        {'label': 'Ana', 'h': 5},
        {'label': 'Bo', 'h': 3},
      ],
    }),
    'towers to compare',
    null,
  ),
  'planks': (JobVis('planks', {'n': 12}), 'planks', null),
  'compare': (
    JobVis('compare', {
      'items': [
        {'who': 'House', 'n': 482},
        {'who': 'House', 'n': 428},
      ],
    }),
    'numbers to compare',
    null,
  ),
  'graph': (
    JobVis('graph', {
      'emoji': '🍋',
      'each': 10,
      'rows': [
        {'label': 'Maria', 'value': 70},
        {'label': 'Theo', 'value': 30},
      ],
    }),
    'picture graph, each picture stands for 10',
    null,
  ),
};

void main() {
  for (final w in [345.0, 600.0]) {
    for (final e in _cases.entries) {
      testWidgets('${e.key} draws at $w', (tester) async {
        final sem = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(width: w, child: JobPicture(e.value.$1)),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel(e.value.$2), findsOneWidget);
        final q = e.value.$3;
        if (q != null && e.key != 'bond') expect(find.text(q), findsWidgets);
        sem.dispose();
      });
    }
  }

  testWidgets('shown fills the question mark; unknown kind is empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            JobPicture(_cases['seq']!.$1, shown: 7),
            const JobPicture(JobVis('nope')),
          ],
        ),
      ),
    );
    expect(find.text('?'), findsNothing);
    expect(find.text('7'), findsOneWidget);
    expect(find.byType(SizedBox), findsWidgets);
  });

  testWidgets('a column answer longer than its rows still fits the grid', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 345,
              child: JobPicture(
                JobVis('column', {'a': 6800, 'b': 4880, 'op': '+'}),
                shown: 11680,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Ten thousands'), findsOneWidget);
  });

  testWidgets('every job and puzzle picture, every band, draws on a phone', (
    tester,
  ) async {
    const jobs = ['bakery', 'station', 'lane', 'market', 'queue', 'land'];
    for (final band in ['A', 'B', 'C', 'D']) {
      for (var seed = 0; seed < 40; seed++) {
        final qs = [
          for (final j in jobs) ...demoJobRound(j, band, math.Random(seed))!,
          ...puzzleRound(band, math.Random(seed)),
        ];
        for (final q in qs) {
          if (q.vis == null) continue;
          for (final shown in [null, q.answer]) {
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 345,
                      child: JobPicture(q.vis!, shown: shown),
                    ),
                  ),
                ),
              ),
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '$band seed $seed shown $shown: ${q.text}',
            );
          }
        }
      }
    }
  });
}
