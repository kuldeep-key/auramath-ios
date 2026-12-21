// Writes every line a child can be shown in the town, one JSON line per
// served question, for the content evals (auramath-backend:
// `python -m auramath.content_eval`).
//
//   flutter test test/content_eval/town_export_test.dart
//   -> build/content_eval/town_items.jsonl
//
// The lines come from the app's own code (TownContent, makeProblem's
// filter, modelFor, the mayor's house lines, compareHint), so the evals
// judge what a child really sees, not a copy of the templates.
import 'dart:convert';
import 'dart:io';

import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:flutter_test/flutter_test.dart';

/// The mayor's house has its own lines (town_flow: houseHints, houseSteps,
/// houseChoices); every other build uses modelFor.
const _houseBuild = 'B01';

/// The ages each band is served to (content.json age_to_band).
Map<String, List<int>> _ages(TownContent c) {
  final out = <String, List<int>>{};
  for (var age = 4; age <= 12; age++) {
    final b = c.bandForAge(age);
    if (b != null) (out[b] ??= []).add(age);
  }
  return out;
}

Map<String, Object?> _piece(
  PieceDef def,
  String band,
  Map<String, int> slots,
  int index, {
  required String kind,
  required bool firstPlay,
  required List<int> ages,
}) {
  final e = Problem(def, band, slots);
  final family = e.family;
  // makeProblem never serves a set whose answer is one of its numbers
  final served = !slots.values.contains(e.answer);
  final house = def.build == _houseBuild && kind == 'piece';
  final Map<String, Object?> texts;
  final List<int> choices;
  if (house) {
    final f = houseFrame(e);
    choices = houseChoices(e, null);
    texts = {
      'question': e.text,
      'decide_prompt': wholeOrPart(e),
      'frame': '${f.$1} ___ ${f.$2}',
      'sentence': houseSentence(e, null),
      'hints': houseHints(e),
      'steps': houseSteps(e),
    };
  } else {
    final m = modelFor(e);
    choices = m.choices(null);
    texts = {
      'question': e.text,
      'decide_prompt': def.decidePrompt,
      'frame': '${m.frame.$1} ___ ${m.frame.$2}',
      'sentence': m.plate(null).sentence,
      'hints': m.hints,
      'steps': m.steps,
      // town_flow, after a wrong card: the unknown "looks short/long"
      'wrong_low':
          'Hmm, that ${m.unknown} looks short. Look at the bars again.',
      'wrong_high':
          'Hmm, that ${m.unknown} looks long. Look at the bars again.',
    };
  }
  return {
    'source': 'town',
    'id': '${def.id}/$band/${firstPlay ? 'first' : index}',
    'kind': kind,
    'piece_id': def.id,
    'build': def.build,
    'piece': def.piece,
    'band': band,
    'ages': ages,
    'family': family,
    'unit': e.unit,
    'upright': def.upright,
    'bars': e.bars,
    'slots': slots,
    'answer': e.answer,
    'choices': choices,
    'first_play': firstPlay,
    'served': served,
    'texts': texts,
  };
}

Map<String, Object?> _check(
  SiteCheck c,
  SiteCheckSet s,
  int index,
  Set<String> sprites,
  Map<String, dynamic> raw, {
  required bool firstPlay,
  required List<int> ages,
}) {
  final numbers = s.options ?? s.givens;
  return {
    'source': 'town',
    'id': '${c.id}/${firstPlay ? 'first' : index}',
    'kind': 'site_check',
    'piece_id': c.before,
    'build': c.build,
    'band': c.band,
    'ages': ages,
    'format': c.format,
    'givens': s.givens,
    // the content's own answer and rule, as written (the app reads only
    // part of it: a tens-and-ones answer, or the gaps of a peg pattern)
    'content_answer': raw['answer'],
    'accept': raw['accept'],
    'input': raw['input'],
    'app_task': _appTask(c, s),
    'options': s.options,
    'answer': s.inOrder ?? s.answer,
    'step': s.step,
    'error_map': s.errorMap,
    'first_play': firstPlay,
    'served': c.enabled,
    // the carts are drawn from art made for some numbers only; any other
    // number gets an empty cart with its number on a sign
    if (c.format == 'F13')
      'pictures': {for (final n in numbers) '$n': sprites.contains('cart-$n')},
    'texts': {
      'question': s.text,
      'reflect': s.reflect,
      if (c.format == 'F13' && numbers.length == 2) ...{
        'compare_hint': compareHint(numbers[0], numbers[1]),
        'compare_why': compareWhy(numbers[0], numbers[1]),
      },
    },
  };
}

/// What the app really asks for this set (town_flow _siteCheck): carts in
/// order, the bigger cart, the next peg, or bundling a number. The evals
/// compare it with what the question says.
Map<String, Object?> _appTask(SiteCheck c, SiteCheckSet s) {
  if (c.format == 'F13') {
    return s.inOrder != null
        ? {'task': 'order', 'answer': s.inOrder}
        : {'task': 'compare', 'answer': s.answer};
  }
  if (c.format == 'F15') {
    final step = s.step ?? s.givens[1] - s.givens[0];
    return {
      'task': 'next_peg',
      'pegs_shown': s.givens,
      'answer': s.answer,
      // town_flow _nextPeg, once the peg is in
      'done_line':
          '${s.givens.join(', ')}, ${s.answer}. Each peg goes up by $step. The peg is in!',
    };
  }
  // every other format: bundle the first given number into tens and ones
  return {'task': 'bundle', 'number': s.givens.first};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('export every line the town can show, for the content evals', () async {
    final c = await TownContent.load();
    final rawChecks = {
      for (final k
          in (jsonDecode(
                    File('assets/town/data/sitechecks.json').readAsStringSync(),
                  )
                  as Map<String, dynamic>)['checks']
              as List)
        (k as Map<String, dynamic>)['id'] as String: k,
    };
    final sprites =
        (jsonDecode(File('assets/town/data/sprites.json').readAsStringSync())
                as Map<String, dynamic>)
            .keys
            .toSet();
    final ages = _ages(c);
    final items = <Map<String, Object?>>[];

    void pieces(PieceDef def, String kind) {
      for (final band in def.bands.keys) {
        final b = def.bands[band]!;
        final a = ages[band] ?? const <int>[];
        items.add(
          _piece(
            def,
            band,
            b.firstPlay,
            0,
            kind: kind,
            firstPlay: true,
            ages: a,
          ),
        );
        for (var i = 0; i < b.sets.length; i++) {
          items.add(
            _piece(
              def,
              band,
              b.sets[i],
              i,
              kind: kind,
              firstPlay: false,
              ages: a,
            ),
          );
        }
      }
    }

    for (final def in c.problems) {
      pieces(def, 'piece');
    }
    for (final crop in c.crops) {
      for (final def in crop.problems) {
        pieces(def, 'crop');
      }
    }
    for (final k in c.siteChecks) {
      final a = ages[k.band] ?? const <int>[];
      final raw = rawChecks[k.id]!;
      items.add(
        _check(
          k,
          k.firstPlay,
          0,
          sprites,
          raw['first_play'] as Map<String, dynamic>,
          firstPlay: true,
          ages: a,
        ),
      );
      for (var i = 0; i < k.sets.length; i++) {
        items.add(
          _check(
            k,
            k.sets[i],
            i,
            sprites,
            (raw['sets'] as List)[i] as Map<String, dynamic>,
            firstPlay: false,
            ages: a,
          ),
        );
      }
    }

    final out = File('build/content_eval/town_items.jsonl')
      ..createSync(recursive: true);
    out.writeAsStringSync('${items.map(jsonEncode).join('\n')}\n');
    expect(items, isNotEmpty);
    // every id once: the evals key their report on it
    expect(items.map((i) => i['id']).toSet().length, items.length);
  });
}
