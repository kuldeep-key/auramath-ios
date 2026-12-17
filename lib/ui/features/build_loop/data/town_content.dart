import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

// The town's content, as the v5 demo ships it (assets/town/data): the
// builds, each build's pieces with their problem templates and number
// sets per band, and the site checks. Read as data, so new builds and
// pieces are content drops, not code.

/// One piece of a build: a bar-model problem whose answer sizes the piece.
class PieceDef {
  PieceDef(Map<String, dynamic> j)
    : id = j['id'] as String,
      build = j['build'] as String,
      piece = j['piece'] as String,
      order = j['piece_order'] as int,
      family = j['family'] as String,
      unit = j['unit'] as String,
      upright = j['bar_orientation'] == 'upright',
      bars = (j['bars'] as Map).cast<String, String>(),
      decidePrompt = j['decide_prompt'] as String? ?? '',
      bands = {
        for (final e in (j['bands'] as Map).entries)
          e.key as String: BandDef(e.value as Map<String, dynamic>),
      };

  final String id, build, piece, family, unit, decidePrompt;
  final int order;
  final bool upright;
  final Map<String, String> bars;
  final Map<String, BandDef> bands;

  BandDef band(String b) => bands[b] ?? bands['B']!;
}

class BandDef {
  BandDef(Map<String, dynamic> j)
    : template = j['template'] as String,
      firstPlay = (j['first_play'] as Map).cast<String, int>(),
      sets = [
        for (final s in j['sets'] as List) (s as Map).cast<String, int>(),
      ],
      bars = (j['bars'] as Map?)?.cast<String, String>(),
      family = j['family'] as String?,
      unit = RegExp(
        r'\} (cm|m)\b',
      ).firstMatch(j['template'] as String)?.group(1);

  final String template;

  /// The unit this band's words use, where it is not the piece's own: the
  /// older bands measure some pieces in cm.
  final String? unit;
  final Map<String, int> firstPlay;
  final List<Map<String, int>> sets;
  final Map<String, String>? bars;
  final String? family;
}

/// What grows on a build once it is finished (carrots on the vegetable
/// patch), and the problems asked when it is picked, in turn. Each pick
/// earns [seeds].
class CropDef {
  CropDef(Map<String, dynamic> j)
    : build = j['build'] as String,
      name = j['crop'] as String,
      seeds = j['seeds'] as int,
      problems = [
        for (final p in j['problems'] as List)
          PieceDef(p as Map<String, dynamic>),
      ];

  final String build, name;
  final int seeds;
  final List<PieceDef> problems;
}

/// A build in the catalogue: what it is, where it goes, what it teaches.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.region,
    required this.seeds,
    required this.pieces,
    required this.art,
    required this.tab,
    required this.tilesW,
    required this.tilesH,
    required this.about,
    required this.why,
  });
  final String id, name, region, art, tab, about, why;
  final int seeds, tilesW, tilesH;
  final List<String> pieces;
}

const regionNames = {
  'R0': 'Town Square',
  'R1': 'Meadow Fields',
  'R2': 'Riverbank',
  'R3': 'Fairground Field',
  'any': 'anywhere',
};

const catalogTabs = [
  (id: 'homes', label: 'Homes', icon: '🏡'),
  (id: 'farm', label: 'Farm', icon: '🌾'),
  (id: 'nature', label: 'Nature', icon: '🌳'),
  (id: 'fun', label: 'Fun', icon: '🎡'),
];

// art, tab, tiles, about, why — the demo's catalogue copy
const _catalog = <String, (String, String, int, int, String, String)>{
  'B01': (
    'mayor_house',
    'homes',
    2,
    2,
    'Your own house, with a stone base, a red roof and a chimney.',
    'Every mayor needs a home!',
  ),
  'B02': (
    'cottage',
    'homes',
    2,
    2,
    'A cosy cottage with a garden, a path and a hedge.',
    'A new family is coming. They need a home.',
  ),
  'B03': (
    'veg_patch',
    'farm',
    3,
    2,
    'Long rows of carrots, beans, pumpkins and potatoes.',
    'Food for everyone in town.',
  ),
  'B04': (
    'barn',
    'farm',
    3,
    2,
    'A big red barn with piles of hay inside.',
    'The animals need somewhere warm to sleep.',
  ),
  'B05': (
    'orchard',
    'farm',
    3,
    2,
    'Rows of apple and plum trees, with a path between them.',
    'Fresh fruit for the whole town.',
  ),
  'B06': (
    'bridge',
    'nature',
    3,
    2,
    'A wooden bridge with rails and a rope.',
    'So everyone can cross the river.',
  ),
  'B07': (
    'mill',
    'farm',
    3,
    3,
    'A windmill with a tower and four big arms.',
    'It turns wheat into flour for bread.',
  ),
  'B08': (
    'bakery',
    'homes',
    3,
    2,
    'A warm bakery with a big oven and shelves of bread and cakes.',
    'Fresh bread every morning!',
  ),
  'B09': (
    'ferris',
    'fun',
    3,
    3,
    'A giant wheel with lights that goes round and round.',
    'The best view of the whole town!',
  ),
  'B10a': (
    'playground',
    'fun',
    3,
    3,
    'A slide, a swing, monkey bars and a sandpit.',
    'Somewhere fun for the children of the town.',
  ),
  'B10b': (
    'carousel',
    'fun',
    2,
    2,
    'A merry-go-round with horses, poles and a flag.',
    'Music and rides for the whole town.',
  ),
  'B11a': (
    'pond',
    'nature',
    2,
    2,
    'A pond with a path and a little jetty.',
    'Ducks and frogs love a pond.',
  ),
  'B11b': (
    'flower_garden',
    'nature',
    2,
    2,
    'Flower beds, a path and a hedge.',
    'Bees and butterflies come to visit.',
  ),
  'B11c': (
    'picnic',
    'nature',
    2,
    2,
    'Picnic tables, a path and a fence.',
    'A sunny spot to eat outside.',
  ),
};

/// A site check: readying the materials before a piece (tens and ones).
class SiteCheck {
  SiteCheck(Map<String, dynamic> j)
    : id = j['id'] as String,
      build = j['build'] as String,
      band = j['band'] as String,
      format = j['format'] as String,
      before = j['before'] as String?,
      enabled = j['enabled'] as bool? ?? true,
      firstPlay = SiteCheckSet(j['first_play'] as Map<String, dynamic>),
      sets = [
        for (final s in j['sets'] as List)
          SiteCheckSet(s as Map<String, dynamic>),
      ];
  final String id, build, band, format;
  final String? before;
  final bool enabled;
  final SiteCheckSet firstPlay;
  final List<SiteCheckSet> sets;
}

class SiteCheckSet {
  SiteCheckSet(Map<String, dynamic> j)
    : text = j['text'] as String,
      givens = (j['givens'] as List).cast<int>(),
      options = (j['options'] as List?)?.cast<int>(),
      answer = j['answer'] is List
          ? (j['answer'] as List).first as int
          : j['answer'] is int
          ? j['answer'] as int
          : 0,
      inOrder = j['answer'] is List && (j['answer'] as List).length > 1
          ? (j['answer'] as List).cast<int>().toList()
          : null,
      step = (j['accept'] as Map?)?['step'] as int?,
      // (an ordering's mistakes are whole orders, not one number)
      errorMap = {
        for (final e in ((j['error_map'] as Map?) ?? const {}).entries)
          if (e.value is int) e.key as String: e.value as int,
      },
      reflect = (j['reflect'] as Map?)?.cast<String, String>() ?? const {};
  final String text;
  final List<int> givens;
  final List<int>? options;
  final int answer;

  /// The whole answer where the question is to put things in order,
  /// smallest first; null for every other question.
  final List<int>? inOrder;
  final int? step;
  final Map<String, int> errorMap;
  final Map<String, String> reflect;

  /// The misconception a wrong answer points at, if the content names it.
  String? errorFor(int v) {
    for (final e in errorMap.entries) {
      if (e.value == v) return e.key;
    }
    return null;
  }
}

/// What to look at to tell which of two numbers is more: the first place
/// where they differ, and for two small numbers the counting order.
String compareHint(int x, int y) {
  if (x < 10 && y < 10) return 'Count up. Which number do you say later?';
  if (x ~/ 100 != y ~/ 100) {
    return 'Look at the hundreds. Which has more hundreds?';
  }
  final hundreds = x >= 100;
  if (x ~/ 10 != y ~/ 10) {
    return hundreds
        ? 'The hundreds are the same. Look at the tens.'
        : 'Look at the tens. Which has more tens?';
  }
  return hundreds
      ? 'The hundreds and the tens are the same. Look at the ones.'
      : 'The tens are the same. Look at the ones.';
}

/// Why the bigger of two numbers is more, in the same words.
String compareWhy(int x, int y) {
  final p = math.max(x, y), m = math.min(x, y);
  String so(int a, int b, String place) =>
      '$a $place is more than $b $place, so $p is more than $m.';
  if (p < 10) return 'When you count up, $p comes after $m. So $p is more.';
  if (p ~/ 100 != m ~/ 100) return so(p ~/ 100, m ~/ 100, 'hundreds');
  final a = p ~/ 10 % 10, b = m ~/ 10 % 10;
  if (a != b) {
    return '${p >= 100 ? 'The hundreds are the same. ' : ''}${so(a, b, 'tens')}';
  }
  return 'The tens are the same. ${so(p % 10, m % 10, 'ones')}';
}

class TownContent {
  TownContent._(
    this._builds,
    this.problems,
    this.siteChecks,
    this._ageToBand,
    this.crops,
  ) {
    catalog = [
      for (final b in _builds)
        if (b['kind'] == 'build' && _catalog.containsKey(b['id']))
          () {
            final c = _catalog[b['id']]!;
            final tier = b['tier'] as String;
            final name = (b['name'] as String).replaceFirst(
              RegExp(r'^Choice: '),
              '',
            );
            return CatalogItem(
              id: b['id'] as String,
              name: name[0].toUpperCase() + name.substring(1),
              region: b['region'] as String,
              seeds: tier == 'T1' || tier == 'choice'
                  ? 10
                  : tier == 'T2'
                  ? 15
                  : tier == 'T5'
                  ? 30
                  : 20,
              pieces: [for (final p in piecesOf(b['id'] as String)) p.piece],
              art: c.$1,
              tab: c.$2,
              tilesW: c.$3,
              tilesH: c.$4,
              about: c.$5,
              why: c.$6,
            );
          }(),
    ];
  }

  final List<Map<String, dynamic>> _builds;
  final Map<String, String> _ageToBand;

  /// The band for a child of [age] (the content's own table); null for an
  /// age it does not list.
  String? bandForAge(int? age) => age == null ? null : _ageToBand['$age'];
  final List<PieceDef> problems;
  final List<SiteCheck> siteChecks;
  late final List<CatalogItem> catalog;

  /// What grows where (assets/town/data/harvest.json).
  final List<CropDef> crops;

  /// The crop that grows on [build] once it is finished, if one does.
  CropDef? cropOf(String build) {
    for (final c in crops) {
      if (c.build == build) return c;
    }
    return null;
  }

  static Future<TownContent> load() async {
    final c =
        jsonDecode(await rootBundle.loadString('assets/town/data/content.json'))
            as Map<String, dynamic>;
    final s =
        jsonDecode(
              await rootBundle.loadString('assets/town/data/sitechecks.json'),
            )
            as Map<String, dynamic>;
    final h =
        jsonDecode(await rootBundle.loadString('assets/town/data/harvest.json'))
            as Map<String, dynamic>;
    return TownContent._(
      (c['builds'] as List).cast<Map<String, dynamic>>(),
      [
        for (final p in c['problems'] as List)
          PieceDef(p as Map<String, dynamic>),
      ],
      s['enabled'] == true
          ? [
              for (final k in s['checks'] as List)
                SiteCheck(k as Map<String, dynamic>),
            ]
          : const [],
      (c['age_to_band'] as Map?)?.cast<String, String>() ?? const {},
      [for (final k in h['crops'] as List) CropDef(k as Map<String, dynamic>)],
    );
  }

  String buildName(String id) =>
      _builds.firstWhere((b) => b['id'] == id)['name'] as String;
  int buildPieces(String id) =>
      _builds.firstWhere((b) => b['id'] == id)['pieces'] as int;

  List<PieceDef> piecesOf(String build) =>
      problems.where((p) => p.build == build).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

  /// The lands in the order they open, the town's own first.
  static const lands = ['R0', 'R1', 'R2', 'R3'];

  /// The lands a child may build in with [built] finished: each opens once
  /// everything in the one before it stands.
  Set<String> openLands(Set<String> built) {
    final open = {lands.first};
    for (var i = 1; i < lands.length; i++) {
      final before = _builds.where(
        (b) => b['kind'] == 'build' && b['region'] == lands[i - 1],
      );
      if (!before.every((b) => built.contains(b['id']))) break;
      open.add(lands[i]);
    }
    return open;
  }

  CatalogItem item(String id) => catalog.firstWhere((c) => c.id == id);

  /// "Barn: Hay loft" — a piece's name for the grown-ups' report.
  String pieceLabel(String pieceId) {
    for (final p in [...problems, for (final c in crops) ...c.problems]) {
      if (p.id == pieceId) return '${buildName(p.build)}: ${p.piece}';
    }
    return pieceId;
  }

  /// A site check of one kind (carts, pegs, planks) to try out.
  SiteCheck? checkToTry(String? kind, String band) {
    final format = const {'carts': 'F13', 'pegs': 'F15', 'planks': 'F11'}[kind];
    if (format == null) return null;
    final build = const {'F13': 'B07', 'F15': 'B05', 'F11': 'B04'}[format];
    SiteCheck? any;
    for (final c in siteChecks) {
      if (c.format != format || c.band != band) continue;
      if (c.build == build) return c;
      any ??= c;
    }
    return any;
  }

  /// The site check that comes before [pieceId] for this band, if any.
  SiteCheck? checkBefore(String pieceId, String band) {
    for (final c in siteChecks) {
      if (c.enabled && c.before == pieceId && c.band == band) return c;
    }
    return null;
  }
}

// ── the problem engine (the demo's `la` / `da`) ──

int answerFor(String family, Map<String, int> t) => switch (family) {
  'PW' => t['a']! + t['b']!,
  'PM' => (t['w'] ?? t['whole']!) - t['a']!,
  'CMm' => t['a']! + t['d']!,
  'CMl' => t['a']! - t['d']!,
  'CE' => t['a']! - t['b']!,
  'CTm' => t['a']! + (t['a']! + t['d']!),
  'CTl' => t['a']! + (t['a']! - t['d']!),
  _ => throw StateError('family $family is not in the town yet'),
};

class Part {
  const Part(this.key, this.label, this.value);
  final String key, label;
  final int value;
}

/// One served problem: a piece's template with a number set filled in.
class Problem {
  Problem(this.def, this.band, this.slots)
    : family = def.band(band).family ?? def.family {
    answer = answerFor(family, slots);
    final b = def.band(band);
    bars = b.bars ?? def.bars;
    text = b.template.replaceAllMapped(
      RegExp(r'\{(\w+)\}'),
      (m) => '${slots[m[1]]}',
    );
    parts = [
      for (final k in ['a', 'b'])
        if (slots.containsKey(k)) Part(k, bars[k] ?? k, slots[k]!),
    ];
  }

  final PieceDef def;
  final String band, family;
  final Map<String, int> slots;
  late final int answer;
  late final String text;
  late final Map<String, String> bars;
  late final List<Part> parts;

  String get unit => def.band(band).unit ?? def.unit;
  String get wholeLabel => bars['whole'] ?? 'whole';
}

bool _sameSlots(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// Picks a number set for [def] in [band] (the demo's `da`): never one
/// whose answer equals a given number (the child could copy it); the
/// first-play set on a first play; otherwise at random, [gentle] among
/// the half with the smaller numbers.
Problem makeProblem(
  PieceDef def,
  String band, {
  bool firstPlay = false,
  Map<String, int>? prefer,
  Map<String, int>? avoid,
  bool gentle = false,
  math.Random? rnd,
}) {
  final r = def.band(band);
  final family = r.family ?? def.family;
  final random = rnd ?? math.Random();
  bool ok(Map<String, int> t) => !t.values.contains(answerFor(family, t));
  var pool = r.sets.where(ok).toList();
  if (avoid != null) {
    final e = pool.where((s) => !_sameSlots(s, avoid)).toList();
    if (e.isNotEmpty) pool = e;
  }
  final preferred = prefer == null
      ? const <Map<String, int>>[]
      : pool
            .where((s) => prefer.entries.every((p) => s[p.key] == p.value))
            .toList();
  final Map<String, int> slots;
  if (preferred.isNotEmpty) {
    slots = preferred[random.nextInt(preferred.length)];
  } else if (firstPlay && ok(r.firstPlay)) {
    slots = r.firstPlay;
  } else {
    if (gentle && pool.length > 1) {
      int size(Map<String, int> t) =>
          [...t.values, answerFor(family, t)].reduce(math.max);
      pool = (pool..sort((a, b) => size(a).compareTo(size(b)))).sublist(
        0,
        (pool.length / 2).ceil(),
      );
    }
    slots = pool.isEmpty ? r.firstPlay : pool[random.nextInt(pool.length)];
  }
  return Problem(def, band, slots);
}

List<int> _fill(Set<int> seen, Iterable<int> more) {
  for (final n in more) {
    if (seen.length >= 4) break;
    if (n >= 1) seen.add(n);
  }
  return seen.toList()..sort();
}

/// The four answer cards for the mayor's house (the demo's `Ba`): the
/// answer, the last wrong try, and near misses.
List<int> houseChoices(Problem e, int? last) {
  final n = e.parts[0].value, r = e.parts[1].value, i = e.answer;
  final o = {i};
  if (last != null && last != i && last > 0) o.add(last);
  return _fill(o, [
    (n - r).abs(),
    i + 1,
    i - 1,
    i + 2,
    math.max(n, r),
    i - 2,
    i + 3,
  ]);
}

List<int> _choices(int answer, List<int> lures, int? last) {
  final r = {answer};
  if (last != null && last > 0 && last != answer) r.add(last);
  return _fill(r, [
    ...lures,
    answer + 1,
    answer - 1,
    answer + 2,
    answer - 2,
    answer + 3,
  ]);
}

// ── the bar picture for a problem (the demo's `Mp`) ──

class Seg {
  const Seg(
    this.v,
    this.cls, {
    this.open = false,
    this.label,
    this.blank = false,
  });
  final int v;

  /// a (yellow), b (blue), b same (striped blue), w (green), d (purple),
  /// d dgap (dashed purple).
  final String cls;

  /// The unknown: a dashed, empty box with a ?.
  final bool open;

  /// Text in the bar instead of its value; [blank] shows nothing at all.
  final String? label;
  final bool blank;
}

class PlateKey {
  const PlateKey(this.cls, this.label, this.val);
  final String cls, label, val;
}

/// What the bar plate shows for a given answer so far.
class Plate {
  const Plate(this.cols, this.keys, this.sentence, this.done, this.max);
  final List<List<Seg>> cols; // each column, bottom segment first
  final List<PlateKey> keys;
  final String sentence;
  final bool done;
  final int max;
}

/// Everything the lesson panel needs to teach one problem.
class ProblemModel {
  const ProblemModel({
    required this.unknown,
    required this.frame,
    required this.choices,
    required this.plate,
    required this.hints,
    required this.steps,
  });
  final String unknown;
  final (String, String) frame;
  final List<int> Function(int? last) choices;
  final Plate Function(int? value) plate;
  final List<String> hints, steps;
}

ProblemModel modelFor(Problem e) {
  final t = e.def;
  final n = e.unit;
  final r = e.slots;
  final i = e.answer;
  final a = e.bars;
  final o = t.upright ? 'tall' : 'long';
  String verb(String s) =>
      (RegExp(r' and |s$').hasMatch(s) && !RegExp(r'grass$').hasMatch(s))
      ? 'are'
      : 'is';
  (String, String) frame(String s) => (
    '${RegExp(r'^(all|both) ').hasMatch(s) ? s[0].toUpperCase() + s.substring(1) : 'The $s'} ${verb(s)}',
    '$n $o.',
  );
  String val(int? v) => v == null ? '?' : '$v $n';
  String? lab(int? v) => v == null ? null : '$v $n';
  // the plate only ever shows the right answer filled in
  int? shown(int? v) => v == i ? v : null;

  switch (e.family) {
    case 'PM':
      final w = r['w'] ?? r['whole']!;
      final pa = r['a']!;
      final miss = a['missing'] ?? a['b'] ?? 'missing part';
      final wl = a['w'] ?? a['whole'] ?? 'whole';
      String sent(int? v) => '$w − $pa = ${v ?? '___'}';
      return ProblemModel(
        unknown: miss,
        frame: frame(miss),
        choices: (last) => _choices(i, [w + pa, w, pa], last),
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [
                Seg(pa, 'a'),
                Seg(math.max(1, w - pa), 'b', open: v == null, label: lab(v)),
              ],
              [Seg(w, 'w')],
            ],
            [
              PlateKey('a', a['a'] ?? '', '$pa $n'),
              PlateKey('b', miss, val(v)),
              PlateKey('w', wl, '$w $n'),
            ],
            sent(v),
            v == i,
            w,
          );
        },
        hints: [
          'Look at the bars. The whole $wl is $w $n. The ${a['a']} is part of it. Which part is missing?',
          'Take the ${a['a']} away from the whole. What is left?',
          '$w take away $pa. Count back $pa from $w.',
        ],
        steps: [
          'The whole $wl is $w $n.',
          'The ${a['a']} is $pa $n. That is one part.',
          'Count back $pa from $w: $w − $pa = $i.',
          '${frame(miss).$1} $i ${frame(miss).$2}',
        ],
      );
    case 'CMm':
    case 'CMl':
      final pa = r['a']!, d = r['d']!;
      final more = e.family == 'CMm';
      final u = a['b'] ?? '';
      String sent(int? v) => '$pa ${more ? '+' : '−'} $d = ${v ?? '___'}';
      return ProblemModel(
        unknown: u,
        frame: frame(u),
        choices: (last) => _choices(i, [more ? pa - d : pa + d, pa, d], last),
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a')],
              more
                  ? [
                      Seg(pa, 'b same', open: v == null, label: lab(v)),
                      Seg(d, 'd', label: '+$d'),
                    ]
                  : [
                      Seg(
                        math.max(1, pa - d),
                        'b',
                        open: v == null,
                        label: lab(v),
                      ),
                      Seg(d, 'd dgap', label: '−$d'),
                    ],
            ],
            [
              PlateKey('a', a['a'] ?? '', '$pa $n'),
              PlateKey('b', u, val(v)),
              PlateKey('d', more ? 'more' : 'less', '$d $n'),
            ],
            sent(v),
            v == i,
            more ? pa + d : pa,
          );
        },
        hints: [
          'Look at the two bars. Is the $u longer or shorter than the ${a['a']}?',
          more
              ? 'The $u is as long as the ${a['a']}, and $d $n more.'
              : 'The $u is the ${a['a']} with $d $n taken off.',
          more ? 'Start at $pa. Count on $d.' : 'Start at $pa. Count back $d.',
        ],
        steps: [
          'The ${a['a']} is $pa $n.',
          'The $u is $d $n ${more ? 'more' : 'less'}.',
          '$pa ${more ? '+' : '−'} $d = $i.',
          '${frame(u).$1} $i ${frame(u).$2}',
        ],
      );
    case 'CE':
      final pa = r['a']!, pb = r['b']!;
      final add = a['add'] ?? 'the bit to add';
      String sent(int? v) => '$pa − $pb = ${v ?? '___'}';
      return ProblemModel(
        unknown: add,
        frame: ('We add', '$n so they match.'),
        choices: (last) => _choices(i, [pa + pb, pa, pb], last),
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a')],
              [
                Seg(pb, 'b'),
                Seg(
                  pa - pb,
                  'd dgap',
                  open: v == null,
                  label: v == null ? null : '+$v',
                ),
              ],
            ],
            [
              PlateKey('a', a['a'] ?? '', '$pa $n'),
              PlateKey('b', a['b'] ?? '', '$pb $n'),
              PlateKey('d', add, val(v)),
            ],
            sent(v),
            v == i,
            pa,
          );
        },
        hints: [
          'Look at the two bars. Which one is shorter?',
          'How much more does the ${a['b']} need to reach the ${a['a']}?',
          'Start at $pb. Count on until you reach $pa.',
        ],
        steps: [
          'The ${a['a']} is $pa $n. The ${a['b']} is $pb $n.',
          'The gap is from $pb up to $pa.',
          '$pa − $pb = $i.',
          'We add $i $n so they match.',
        ],
      );
    case 'CTm':
    case 'CTl':
      final pa = r['a']!, d = r['d']!;
      final more = e.family == 'CTm';
      final u = more ? pa + d : pa - d;
      final wl = a['whole'] ?? 'whole';
      String sent(int? v) => '$pa + $u = ${v ?? '___'}';
      return ProblemModel(
        unknown: wl,
        frame: frame(wl),
        choices: (last) =>
            _choices(i, [pa + d, u, more ? pa + d + 1 : pa - d + 1], last),
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a')],
              more
                  ? [Seg(pa, 'b same', blank: true), Seg(d, 'd', label: '+$d')]
                  : [Seg(u, 'b', blank: true), Seg(d, 'd dgap', label: '−$d')],
              [Seg(i, 'w', open: v == null, label: lab(v))],
            ],
            [
              PlateKey('a', a['a'] ?? '', '$pa $n'),
              PlateKey('b', a['b'] ?? '', '${more ? '+' : '−'}$d $n'),
              PlateKey('w', wl, val(v)),
            ],
            sent(v),
            v == i,
            math.max(i, pa + d),
          );
        },
        hints: [
          'Two steps! First, how long is the ${a['b']}?',
          'The ${a['b']} is $pa ${more ? '+' : '−'} $d = $u $n. Now put both together.',
          '$pa + $u. Start at ${math.max(pa, u)} and count on.',
        ],
        steps: [
          'The ${a['a']} is $pa $n.',
          'The ${a['b']} is $d $n ${more ? 'more' : 'less'}: $pa ${more ? '+' : '−'} $d = $u.',
          'Both together: $pa + $u = $i.',
          '${frame(wl).$1} $i ${frame(wl).$2}',
        ],
      );
    default:
      final pa = r['a']!, pb = r['b']!;
      final wl = a['whole'] ?? 'whole';
      String sent(int? v) => '$pa + $pb = ${v ?? '___'}';
      return ProblemModel(
        unknown: wl,
        frame: frame(wl),
        choices: (last) =>
            _choices(i, [(pa - pb).abs(), math.max(pa, pb)], last),
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a'), Seg(pb, 'b')],
              [Seg(i, 'w', open: v == null, label: lab(v))],
            ],
            [
              PlateKey('a', a['a'] ?? '', '$pa $n'),
              PlateKey('b', a['b'] ?? '', '$pb $n'),
              PlateKey('w', wl, val(v)),
            ],
            sent(v),
            v == i,
            pa + pb,
          );
        },
        hints: [
          'Look at the two bars, the ${a['a']} and the ${a['b']}. Which bar is still missing?',
          'Put the ${a['a']} and the ${a['b']} end to end.',
          'Start at the bigger one, ${math.max(pa, pb)}. Count on ${math.min(pa, pb)}.',
        ],
        steps: [
          'The ${a['a']} and the ${a['b']} are the parts.',
          'Start at the bigger part, ${math.max(pa, pb)}.',
          '$pa + $pb = $i.',
          '${frame(wl).$1} $i ${frame(wl).$2}',
        ],
      );
  }
}

// ── the mayor's house lines (the demo's `pa`, `ha`, `ga`, `_a`) ──

String _isAre(String s) => s.contains(' and ') ? 'are' : 'is';

(String, String) houseFrame(Problem e) =>
    ('The ${e.wholeLabel} ${_isAre(e.wholeLabel)}', '${e.unit} tall.');

String houseSentence(Problem e, int? v) =>
    '${e.parts[0].value} + ${e.parts[1].value} = ${v ?? '___'}';

String wholeOrPart(Problem e) =>
    'Is the ${e.parts[1].value} ${e.unit} ${e.parts[1].label} the whole, or a part?';

List<String> houseHints(Problem e) {
  final t = e.parts[0], n = e.parts[1];
  return [
    'Look at the two bars, the ${t.label} and the ${n.label}. Which bar is still missing?',
    'In the bond, ${t.value} and ${n.value} are the parts. What goes in the top circle for the ${e.wholeLabel}?',
    'Put the ${t.label} and the ${n.label} end to end. How tall is that?',
  ];
}

List<String> houseSteps(Problem e) {
  final t = e.parts[0], n = e.parts[1];
  final r = math.max(t.value, n.value), i = math.min(t.value, n.value);
  // a short hop is counted out; nobody counts 128 steps one by one
  final count = [for (var k = 0; k < i && i <= 10; k++) r + k + 1].join(', ');
  final f = houseFrame(e);
  return [
    'The bond: ? on top, ${t.value} and ${n.value} below. The ${t.label} and the ${n.label} are the parts.',
    'Start at the bigger part, $r.',
    i <= 10
        ? 'Count on $i ${i == 1 ? 'step' : 'steps'}: $count.'
        : 'Now add the other part, $i.',
    '${t.value} + ${n.value} = ${e.answer}. ${f.$1} ${e.answer} ${f.$2}',
  ];
}

// ── the session log (the demo's `va`) ──

class PieceLog {
  PieceLog(this.id, this.answer) : started = DateTime.now();
  final String id;
  final int answer;
  final DateTime started;
  final tries = <int>[];
  int hintsAsked = 0;

  /// clean (right first time), fixed (spotted and fixed), taught.
  String? outcome;
}

class SiteCheckLog {
  SiteCheckLog(this.id, this.format);
  final String id, format;
  final tries = <int>[];
  String outcome = 'clean'; // clean, fixed, shown
}

class TownSession {
  final log = <PieceLog>[];
  final checks = <SiteCheckLog>[];
  int seeds = 0;

  PieceLog start(Problem e) {
    final t = PieceLog(e.def.id, e.answer);
    log.add(t);
    return t;
  }

  bool attempt(PieceLog e, int v) {
    e.tries.add(v);
    return v == e.answer;
  }

  void finishPiece(PieceLog e, bool taught) => e.outcome = taught
      ? 'taught'
      : e.tries.length == 1
      ? 'clean'
      : 'fixed';
}
