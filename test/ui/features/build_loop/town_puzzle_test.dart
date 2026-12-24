import 'dart:math' as math;

import 'package:auramath/ui/features/build_loop/data/puzzle_items.dart';
import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/data/town_spec.dart';
import 'package:auramath/ui/features/build_loop/ui/job_pictures.dart';
import 'package:auramath/ui/features/build_loop/ui/job_round_sheet.dart';
import 'package:flutter/material.dart' show MaterialApp, Scaffold;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'town_harness.dart';

// QST-19: the puzzle round's new activity types. Taps and numbers only;
// every right answer counts.

/// Evaluates "a + b = c" / "a − b = c".
bool _true(String s) {
  final m = RegExp(r'^(\d+) ([+−]) (\d+) = (\d+)$').firstMatch(s)!;
  final a = int.parse(m[1]!), b = int.parse(m[3]!), c = int.parse(m[4]!);
  return (m[2] == '+' ? a + b : a - b) == c;
}

void main() {
  test('every band, many seeds: three different puzzles, the answer among '
      'distinct cards, and only right cards count', () {
    final fmts = <String, Set<String>>{};
    for (final band in ['A', 'B', 'C', 'D']) {
      for (var seed = 0; seed < 300; seed++) {
        final qs = puzzleRound(band, math.Random(seed));
        expect(qs, hasLength(3));
        if (qs.first.fmt == 'CH') {
          // a chained pair: the second uses the first one's answer, and
          // has an unchained stand-in
          expect(qs[1].fmt, 'CH');
          expect(qs[1].text, contains('${qs[0].answer} cm'));
          expect(qs[1].unchained, isNotNull);
          expect(qs[1].unchained!.text, isNot(contains('lemon')));
          expect(qs[2].fmt, isNot('CH'));
        } else {
          expect({for (final q in qs) q.fmt}, hasLength(3), reason: band);
        }
        for (final JobQuestion q in qs) {
          (fmts[band] ??= {}).add(q.fmt!);
          final cards = q.choices!;
          expect(cards.toSet(), hasLength(cards.length), reason: q.text);
          expect(cards, contains(q.answer));
          expect(cards.every((c) => c >= 0), isTrue);
          expect(q.isRight(q.answer), isTrue);
          expect(cards.where((c) => !q.isRight(c)), isNotEmpty);
          String label(int c) => q.labels?.call(c) ?? '$c';
          switch (q.fmt) {
            case 'F8': // decoy: right exactly when the sentence is true
              for (final c in cards) {
                expect(q.isRight(c), _true(label(c)), reason: label(c));
              }
            case 'F2': // pairs: right exactly when they make the number
              final n = int.parse(
                RegExp(r'make (\d+)').firstMatch(q.text)![1]!,
              );
              for (final c in cards) {
                final p = RegExp(
                  r'\d+',
                ).allMatches(label(c)).map((m) => int.parse(m[0]!));
                expect(
                  q.isRight(c),
                  p.reduce((a, b) => a + b) == n,
                  reason: label(c),
                );
              }
              expect(cards.where(q.isRight), hasLength(2));
            case 'X': // a number it doesn't need: the card using it is there
              final nums = RegExp(
                r'\d+',
              ).allMatches(q.text).map((m) => int.parse(m[0]!)).toList();
              expect(q.answer, nums[0] + nums[1]);
              expect(cards, contains(nums[0] + nums[1] + nums[2]));
            case 'F16': // missing digit: the sum holds with it put back
              final v = q.vis!;
              expect(v.n('a')! + v.n('b')!, v.n('sum'));
              final row = v.s('gap')![0],
                  i = int.parse(v.s('gap')!.substring(1));
              expect('${v.n(row)}'[i], '${q.answer}');
            case 'F17':
              final g = q.vis!.l('groups')!.cast<int>();
              expect(q.answer, g.reduce((a, b) => a + b));
            case 'PG': // a picture graph: whole pictures, at most 10 a row
              final each = q.vis!.n('each')!;
              final rows = q.vis!.l('rows')!.cast<Map<String, Object?>>();
              final v = [for (final r in rows) r['value']! as int];
              for (final x in v) {
                expect(x % each, 0);
                expect(x ~/ each, inInclusiveRange(1, 10));
              }
              expect(
                q.answer,
                q.text.contains('in all') ? v[0] + v[1] : v[0] - v[1],
              );
            case 'HA': // the hidden amount: answer, showing and whole
              final showing = q.vis!.n('showing')!;
              expect(
                cards,
                containsAll([q.answer, showing, q.answer + showing]),
              );
              expect(cards, hasLength(band == 'A' ? 3 : 4));
            case 'F11':
              final n = int.parse(RegExp(r'^\d+').firstMatch(q.text)![0]!);
              final m = RegExp(
                r'(\d+) tens and (\d+) ones',
              ).firstMatch(label(q.answer))!;
              expect(int.parse(m[1]!) * 10 + int.parse(m[2]!), n);
          }
          // a way to look again, never "Not quite" (WRG-01)
          expect(q.hint, isNot(contains('Not quite')));
        }
      }
    }
    expect(fmts['A'], containsAll(['F17', 'F2', 'S1', 'F8', 'HA']));
    expect(fmts['B'], contains('X'));
    expect(
      fmts['C'],
      containsAll(['F16', 'F11', 'X', 'F8', 'F2', 'S1', 'PG', 'CH']),
    );
    expect(fmts['A'], isNot(contains('PG')));
    expect(fmts['A'], isNot(contains('CH')));
  });

  Future<TownHarness> day2(WidgetTester tester, TownSpec spec) async {
    final store = MemoryKeyStore();
    await store.write(
      'town.local',
      jsonEncode({
        'v': 1,
        'savedAt': 1,
        'introSeen': true,
        'seeds': 10,
        'house': {
          'walls': 3,
          'roof': 5,
          'chimneyTop': 6,
          'pieces': 3,
          'done': true,
        },
        'builds': [
          {'id': 'B01', 'at': 1},
        ],
        'placed': [],
        'visits': ['2026-12-16'],
      }),
    );
    final h = TownHarness(tester, 'puzzle');
    await h.open(
      repository: TownRepository(
        ApiClient(
          baseUrl: 'http://test',
          bearer: () => 'token',
          client: MockClient((_) async => throw StateError('not asked')),
        ),
        store,
      ),
      now: () => DateTime(2026, 12, 17, 10),
      spec: spec,
    );
    await h.settle(500, 4);
    return h;
  }

  testWidgets('with the flag: the puzzle job is on day 2\'s list, and its '
      'round is answered by cards', (tester) async {
    final h = await day2(tester, const TownSpec(newActivities: true));
    expect(h.flow.townDay, 2);
    expect([for (final j in h.flow.jobsToday) j.id], contains('puzzle'));
    await tester.tap(find.byKey(const ValueKey('town-jobs')));
    await h.settle(500, 3);
    await h.tap('Puzzles with Grandpa Bramble');
    await h.settle(500, 3);
    // Grandpa Bramble is the town's fox, not a grandpa face
    expect(find.text('👴'), findsNothing);
    for (var i = 0; i < 3; i++) {
      final q = h.flow.lastRound![i];
      expect(find.byType(JobPicture), findsOneWidget);
      await h.shot('q$i');
      await tester.tap(find.byKey(ValueKey('job-card-${q.answer}')));
      await h.settle(600, 4);
    }
    expect(find.text('Thank you, Mayor!'), findsOneWidget);
    await h.close();
  });

  testWidgets('without the flag: no puzzle job', (tester) async {
    final h = await day2(tester, const TownSpec());
    expect([for (final j in h.flow.jobsToday) j.id], isNot(contains('puzzle')));
    await h.close();
  });

  group('a chained pair in the round sheet', () {
    List<JobQuestion> pair() {
      for (var seed = 0; ; seed++) {
        final qs = puzzleRound('C', math.Random(seed));
        if (qs.first.fmt == 'CH') return qs;
      }
    }

    Future<void> pump(WidgetTester tester, List<JobQuestion> qs) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: JobRoundSheet(
                job: puzzleJob,
                questions: qs,
                say: (_) {},
                onDone: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> card(WidgetTester tester, int v) async {
      await tester.ensureVisible(find.byKey(ValueKey('job-card-$v')));
      await tester.tap(find.byKey(ValueKey('job-card-$v')));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('right first try: the next one uses that answer', (
      tester,
    ) async {
      final qs = pair();
      await pump(tester, qs);
      await card(tester, qs[0].answer);
      expect(find.text(qs[1].text), findsOneWidget);
    });

    testWidgets('a miss first: the next one is served unchained', (
      tester,
    ) async {
      final qs = pair();
      await pump(tester, qs);
      await card(tester, qs[0].choices!.firstWhere((c) => !qs[0].isRight(c)));
      await card(tester, qs[0].answer);
      expect(find.text(qs[1].text), findsNothing);
      expect(find.text(qs[1].unchained!.text), findsOneWidget);
    });
  });

  testWidgets('the hidden amount: a wrong card leaves the rock, a right '
      'one lifts it', (tester) async {
    late JobQuestion q;
    for (var seed = 0; ; seed++) {
      final qs = puzzleRound('A', math.Random(seed));
      if (qs.first.fmt == 'HA') {
        q = qs.first;
        break;
      }
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: JobRoundSheet(
              job: puzzleJob,
              questions: [q, q],
              say: (_) {},
              onDone: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('🪨'), findsOneWidget);
    final wrong = q.choices!.firstWhere((c) => c != q.answer);
    await tester.tap(find.byKey(ValueKey('job-card-$wrong')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('🪨'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('job-card-${q.answer}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('🪨'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
  });
}
