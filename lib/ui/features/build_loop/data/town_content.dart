import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import 'worked_steps.dart';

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
      realSize = (j['real_size_m'] as List?)?.cast<num>(),
      bands = {
        for (final e in (j['bands'] as Map).entries)
          e.key as String: BandDef(e.value as Map<String, dynamic>),
      };

  final String id, build, piece, family, unit, decidePrompt;
  final int order;
  final bool upright;

  /// How small and how big the real thing could be, in metres (the
  /// content evals check every number against it).
  final List<num>? realSize;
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
      unit =
          j['unit'] as String? ??
          RegExp(r'\} (cm|m)\b').firstMatch(j['template'] as String)?.group(1),
      counts = j['counts'] == true;

  final String template;

  /// The unit this band's words use, where it is not the piece's own. The
  /// data sets it per band and building (tool/town_number_sets.py: 1st
  /// grade counts blocks, the mayor's house clay blocks, 3rd and 4th grade
  /// nails, tiles, seeds and the like, D-2026-12-24-07).
  final String? unit;

  /// The band counts things ("The roof has 188 tiles."), not a length
  /// ("The wall is 4 m tall.").
  final bool counts;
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
      materials = j['materials'] as String? ?? 'planks',
      enabled = j['enabled'] as bool? ?? true,
      firstPlay = SiteCheckSet(j['first_play'] as Map<String, dynamic>),
      sets = [
        for (final s in j['sets'] as List)
          SiteCheckSet(s as Map<String, dynamic>),
      ];
  final String id, build, band, format;
  final String? before;

  /// What the check readies, in the content's words ("planks", "bolts").
  final String materials;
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
      _sequence = ((j['accept'] as Map?)?['sequence'] as List?)?.cast<int>(),
      _gaps = ((j['accept'] as Map?)?['gaps'] as List?)?.cast<int>(),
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
  final List<int>? _sequence, _gaps;
  final Map<String, int> errorMap;
  final Map<String, String> reflect;

  // ── pegs ──

  bool get _pattern =>
      _sequence != null &&
      _gaps != null &&
      _gaps.isNotEmpty &&
      _gaps.every((g) => g >= 0 && g < _sequence.length);

  /// The pegs as the child sees them, in their places: a number, or null
  /// for an empty peg (one at the end, or two along the row).
  List<int?> get pegs => _pattern
      ? [
          for (var k = 0; k < _sequence!.length; k++)
            _gaps!.contains(k) ? null : _sequence[k],
        ]
      : [...givens, null];

  /// What goes on each empty peg, first empty peg first.
  List<int> get pegAnswers =>
      _pattern ? [for (final g in _gaps!) _sequence![g]] : [answer];

  /// How much each peg goes up by (less than nought: down by).
  int get pegStep => step ?? givens[1] - givens[0];

  /// The whole row once every peg is in, said in order.
  String get pegDoneLine {
    final row = _pattern ? _sequence! : [...givens, answer];
    final s = pegStep;
    return '${row.join(', ')}. Each peg goes ${s < 0 ? 'down' : 'up'} by '
        '${s.abs()}. ${pegAnswers.length > 1 ? 'The pegs are in!' : 'The peg is in!'}';
  }

  // ── planks ──

  /// What is in the cart: boxes of 100, bundles of ten and loose ones.
  /// Counts given (bundles to a number) are taken as they are; one number
  /// given is split into its places.
  ({int hundreds, int tens, int ones}) get planks {
    if (givens.length >= 3) {
      return (hundreds: givens[0], tens: givens[1], ones: givens[2]);
    }
    if (givens.length == 2) {
      return (hundreds: 0, tens: givens[0], ones: givens[1]);
    }
    final n = givens.first;
    return (hundreds: n ~/ 100, tens: n ~/ 10 % 10, ones: n % 10);
  }

  int get planksTotal {
    final p = planks;
    return p.hundreds * 100 + p.tens * 10 + p.ones;
  }

  /// The cart said in places: "5 hundreds, 2 tens and 0 ones",
  /// "1 ten and 5 ones".
  String get planksSaid {
    final p = planks;
    final big = [
      if (p.hundreds > 0) placeCount(p.hundreds, 'hundreds'),
      placeCount(p.tens, 'tens'),
    ].join(', ');
    return '$big and ${placeCount(p.ones, 'ones')}';
  }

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

/// "1 ten", "4 tens", "1 one", "0 ones": a count of a place, said right.
String placeCount(int n, String places) =>
    '$n ${n == 1 ? places.substring(0, places.length - 1) : places}';

/// Why the bigger of two numbers is more, in the same words.
String compareWhy(int x, int y) {
  final p = math.max(x, y), m = math.min(x, y);
  String so(int a, int b, String place) =>
      '${placeCount(a, place)} ${a == 1 ? 'is' : 'are'} more than '
      '${placeCount(b, place)}, so $p is more than $m.';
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
    this.crops, {
    this.bankVersion = '',
  }) {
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

  /// QST-22: the bank's name and when it was synced.
  final String bankVersion;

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
      // QST-22: which bank every problem comes from
      bankVersion: '${c['synced_from'] ?? ''}@${c['synced_at'] ?? ''}',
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
      (m) => withCommas(slots[m[1]]!),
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
  bool get counts => def.band(band).counts;
  String get wholeLabel => bars['whole'] ?? 'whole';
}

bool _sameSlots(Map<String, int> a, Map<String, int> b) =>
    a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

/// Picks a number set for [def] in [band] (the demo's `da`): never one
/// whose answer equals a given number (the child could copy it); the
/// first-play set on a first play; otherwise at random, [gentle] among
/// the half with the smaller numbers, [harder] among the half with the
/// bigger ones.
Problem makeProblem(
  PieceDef def,
  String band, {
  bool firstPlay = false,
  Map<String, int>? prefer,
  Map<String, int>? avoid,
  bool gentle = false,
  bool harder = false,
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
    if ((gentle || harder) && pool.length > 1) {
      int size(Map<String, int> t) =>
          [...t.values, answerFor(family, t)].reduce(math.max);
      final half = (pool.length / 2).ceil();
      pool.sort((a, b) => size(a).compareTo(size(b)));
      pool = gentle ? pool.sublist(0, half) : pool.sublist(pool.length - half);
    }
    slots = pool.isEmpty ? r.firstPlay : pool[random.nextInt(pool.length)];
  }
  return Problem(def, band, slots);
}

/// Four answer cards: [answer], the child's last try, then [more] in turn,
/// with the answer spread evenly over the four places. A child must not
/// learn that it is never the biggest card, or never the smallest.
List<int> _cards(int answer, int? last, Iterable<int> more) {
  final pool = <int>[];
  for (final n in [
    ...more,
    for (var k = 1; k <= 12; k++) ...[answer + k, answer - k],
  ]) {
    if (n >= 1 && n != answer && n != last && !pool.contains(n)) pool.add(n);
  }
  final kept = <int>{answer};
  if (last != null && last > 0 && last != answer) kept.add(last);
  // how many cards sit above the answer: one of 0 to 3, by the numbers
  // (the same question always gets the same cards)
  final below = pool.where((n) => n < answer).length + (kept.length - 1);
  var above = (answer * 7 + more.fold(0, (s, n) => s + n)) % 4;
  above = math.max(above, 3 - math.min(3, below));
  int count(bool up) =>
      kept.where((n) => n != answer && (n > answer) == up).length;
  for (final n in pool) {
    if (kept.length >= 4) break;
    final up = n > answer;
    if (up ? count(true) < above : count(false) < 3 - above) kept.add(n);
  }
  for (final n in pool) {
    if (kept.length >= 4) break;
    kept.add(n);
  }
  return kept.toList()..sort();
}

/// The four answer cards for the mayor's house (the demo's `Ba`): the
/// answer, the last wrong try, and near misses.
List<int> houseChoices(Problem e, int? last) =>
    _cards(e.answer, last, houseMistakes(e));

/// The answers the house's mistakes give: the parts' difference, or one
/// part taken for the whole.
List<int> houseMistakes(Problem e) {
  final n = e.parts[0].value, r = e.parts[1].value;
  return [(n - r).abs(), math.max(n, r)];
}

// ── words the lines are made of ──

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "is" or "are" for a bar's name: "the walls are", "both rows are",
/// "the walls and roof are", "all the fence is".
String isAre(String s) {
  // "the part with stones is": one part
  final head = s.split(' with ').first;
  return !s.startsWith('all ') &&
          (head.contains(' and ') ||
              s.startsWith('both ') ||
              (head.endsWith('s') && !head.endsWith('grass')))
      ? 'are'
      : 'is';
}

/// "has" or "have" for a bar's name, where a band counts things.
String hasHave(String s) => isAre(s) == 'are' ? 'have' : 'has';

/// A bar's name with "the" in front, unless it has its own word for it.
String _the(String s) => RegExp(r'^(all|both) ').hasMatch(s) ? s : 'the $s';

/// The whole, said once: "the whole wall", "the whole path" (its name
/// already says whole), "both rows", "all the fence".
String _theWhole(String s) =>
    RegExp(r'^(all|both|whole) ').hasMatch(s) ? _the(s) : 'the whole $s';

/// A long hop in jumps a child can make, a place at a time: "1 hundred,
/// then 4 tens, then 8 ones".
String _jumps(int n) => [
  if (n >= 100) placeCount(n ~/ 100, 'hundreds'),
  if (n % 100 >= 10) placeCount(n % 100 ~/ 10, 'tens'),
  if (n % 10 > 0) placeCount(n % 10, 'ones'),
].join(', then ');

/// How to count on [by] from [from]: in ones for a short hop, in jumps of
/// hundreds, tens and ones for a long one. Nobody counts 148 steps.
String countOn(int from, int by) => by <= 10
    ? 'Start at $from. Count on $by.'
    : 'Start at $from. Jump on ${_jumps(by)}.';

String countBack(int from, int by) => by <= 10
    ? 'Start at $from. Count back $by.'
    : 'Start at $from. Jump back ${_jumps(by)}.';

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

  /// The unknown: only a ?, with no length and no outline until answered.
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
    required this.tooSmall,
    required this.tooBig,
    this.mistakes = const [],
  });
  final String unknown;
  final (String, String) frame;
  final List<int> Function(int? last) choices;

  /// The answers the problem's mistakes give (QST-11: the wrong cards).
  final List<int> mistakes;
  final Plate Function(int? value) plate;
  final List<String> hints, steps;

  /// What the fox says after an answer that is too small, or too big.
  final String tooSmall, tooBig;
}

ProblemModel modelFor(Problem e) {
  final t = e.def;
  final n = e.unit;
  final r = e.slots;
  final i = e.answer;
  final a = e.bars;
  // a band that counts things (D-2026-12-24-07) has, has more or fewer
  final c = e.counts;
  String be(String s) => c ? hasHave(s) : isAre(s);
  final o = c ? 'many' : (t.upright ? 'tall' : 'long');
  // a pile, a tree or a wheel is taller; a row, a rope or a path longer
  final more = c ? 'more' : (t.upright ? 'taller' : 'longer');
  final less = c ? 'fewer' : 'less';
  (String, String) frame(String s) => c
      ? ('${_cap(_the(s))} ${hasHave(s)}', '$n.')
      : ('${_cap(_the(s))} ${isAre(s)}', '$n $o.');
  String val(int? v) => v == null ? '?' : '$v $n';
  String? lab(int? v) => v == null ? null : '$v $n';
  // the plate only ever shows the right answer filled in
  int? shown(int? v) => v == i ? v : null;
  final tooSmall = c
      ? 'Hmm, that is too few. Look at the bars again.'
      : 'Hmm, that looks too short. Look at the bars again.';
  final tooBig = c
      ? 'Hmm, that is too many. Look at the bars again.'
      : 'Hmm, that looks too ${t.upright ? 'tall' : 'long'}. '
            'Look at the bars again.';

  switch (e.family) {
    case 'PM':
      final w = r['w'] ?? r['whole']!;
      final pa = r['a']!;
      final miss = a['missing'] ?? a['b'] ?? 'missing part';
      final wl = a['w'] ?? a['whole'] ?? 'whole';
      final part = a['a'] ?? 'part';
      String sent(int? v) => '$w − $pa = ${v ?? '___'}';
      return ProblemModel(
        unknown: miss,
        frame: frame(miss),
        choices: (last) => _cards(i, last, [w + pa, w, pa]),
        mistakes: [w + pa, w, pa],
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
              PlateKey('a', part, '$pa $n'),
              PlateKey('b', miss, val(v)),
              PlateKey('w', wl, '$w $n'),
            ],
            sent(v),
            v == i,
            w,
          );
        },
        hints: [
          'Look at the bars. ${_cap(_theWhole(wl))} ${be(wl)} $w $n. '
              '${_cap(_the(part))} ${isAre(part)} part of it. Which part is missing?',
          'Take ${_the(part)} away from the whole. What is left?',
          // a long way back to a small answer: count up the short gap
          pa > 10 && i <= 10
              ? '$w take away $pa. Start at $pa. Count on until you reach $w.'
              : '$w take away $pa. ${countBack(w, pa)}',
        ],
        steps: [
          '${_cap(_theWhole(wl))} ${be(wl)} $w $n.',
          '${_cap(_the(part))} ${be(part)} $pa $n. That is one part.',
          pa <= 10
              ? 'Count back $pa from $w: $w − $pa = $i.'
              : 'Take $pa away from $w: $w − $pa = $i.',
          '${frame(miss).$1} $i ${frame(miss).$2}',
        ],
        tooSmall: tooSmall,
        tooBig: tooBig,
      );
    case 'CMm':
    case 'CMl':
      final pa = r['a']!, d = r['d']!;
      final plus = e.family == 'CMm';
      final u = a['b'] ?? '';
      final ref = a['a'] ?? '';
      String sent(int? v) => '$pa ${plus ? '+' : '−'} $d = ${v ?? '___'}';
      return ProblemModel(
        unknown: u,
        frame: frame(u),
        choices: (last) => _cards(i, last, [plus ? pa - d : pa + d, pa, d]),
        mistakes: [plus ? pa - d : pa + d, pa, d],
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a')],
              plus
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
              PlateKey('a', ref, '$pa $n'),
              PlateKey('b', u, val(v)),
              PlateKey('d', plus ? 'more' : 'less', '$d $n'),
            ],
            sent(v),
            v == i,
            plus ? pa + d : pa,
          );
        },
        hints: [
          c
              ? 'Look at the two bars. ${isAre(u) == 'are' ? 'Do' : 'Does'} '
                    '${_the(u)} have more or fewer than ${_the(ref)}?'
              : 'Look at the two bars. ${_cap(isAre(u))} ${_the(u)} $more or '
                    'shorter than ${_the(ref)}?',
          plus
              ? '${_cap(_the(u))} ${be(u)} as $o as ${_the(ref)}, and $d $n more.'
              : c
              ? '${_cap(_the(u))} ${be(u)} $d $n fewer than ${_the(ref)}.'
              : '${_cap(_the(u))} ${isAre(u)} ${_the(ref)} with $d $n taken off.',
          plus
              ? countOn(pa, d)
              : d > 10 && i <= 10
              ? 'Start at $d. Count on until you reach $pa.'
              : countBack(pa, d),
        ],
        steps: [
          '${_cap(_the(ref))} ${be(ref)} $pa $n.',
          '${_cap(_the(u))} ${be(u)} $d $n ${plus ? 'more' : less}.',
          '$pa ${plus ? '+' : '−'} $d = $i.',
          '${frame(u).$1} $i ${frame(u).$2}',
        ],
        tooSmall: tooSmall,
        tooBig: tooBig,
      );
    case 'CE':
      final pa = r['a']!, pb = r['b']!;
      final add = a['add'] ?? 'the bit to add';
      final big = a['a'] ?? '', small = a['b'] ?? '';
      String sent(int? v) => '$pa − $pb = ${v ?? '___'}';
      return ProblemModel(
        unknown: add,
        frame: ('We add', '$n so they match.'),
        choices: (last) => _cards(i, last, [pa + pb, pa, pb]),
        mistakes: [pa + pb, pa, pb],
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
              PlateKey('a', big, '$pa $n'),
              PlateKey('b', small, '$pb $n'),
              PlateKey('d', add, val(v)),
            ],
            sent(v),
            v == i,
            pa,
          );
        },
        hints: [
          'Look at the two bars. Which one is shorter?',
          'How much more ${isAre(small) == 'are' ? 'do' : 'does'} ${_the(small)} '
              'need to reach ${_the(big)}?',
          pa - pb <= 10
              ? 'Start at $pb. Count on until you reach $pa.'
              : 'Start at $pb. Jump on in tens, then in ones, until you reach $pa.',
        ],
        steps: [
          '${_cap(_the(big))} ${be(big)} $pa $n. '
              '${_cap(_the(small))} ${be(small)} $pb $n.',
          'The gap is from $pb up to $pa.',
          '$pa − $pb = $i.',
          'We add $i $n so they match.',
        ],
        tooSmall: tooSmall,
        tooBig: tooBig,
      );
    case 'CTm':
    case 'CTl':
      final pa = r['a']!, d = r['d']!;
      final plus = e.family == 'CTm';
      final u = plus ? pa + d : pa - d;
      final op = plus ? '+' : '−';
      final wl = a['whole'] ?? 'whole';
      final first = a['a'] ?? '', second = a['b'] ?? '';
      // the first step stays the child's to work out: the line shows how
      // to get it, not what it is
      String sent(int? v) =>
          v == null ? '$pa + ($pa $op $d) = ___' : '$pa + $u = $v';
      return ProblemModel(
        unknown: wl,
        frame: frame(wl),
        choices: (last) =>
            _cards(i, last, [pa + d, u, plus ? pa + d + 1 : pa - d + 1]),
        mistakes: [pa + d, u, plus ? pa + d + 1 : pa - d + 1],
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a')],
              plus
                  ? [Seg(pa, 'b same', blank: true), Seg(d, 'd', label: '+$d')]
                  : [Seg(u, 'b', blank: true), Seg(d, 'd dgap', label: '−$d')],
              [Seg(i, 'w', open: v == null, label: lab(v))],
            ],
            [
              PlateKey('a', first, '$pa $n'),
              PlateKey('b', second, '$op$d $n'),
              PlateKey('w', wl, val(v)),
            ],
            sent(v),
            v == i,
            math.max(i, pa + d),
          );
        },
        hints: [
          c
              ? 'Two steps! First, how many $n ${isAre(second) == 'are' ? 'do' : 'does'} '
                    '${_the(second)} have?'
              : 'Two steps! First, how $o ${isAre(second)} ${_the(second)}?',
          '${_cap(_the(second))} ${be(second)} $pa $op $d. Work that out, '
              'then put both together.',
          '$pa + $u. ${countOn(math.max(pa, u), math.min(pa, u))}',
        ],
        steps: [
          '${_cap(_the(first))} ${be(first)} $pa $n.',
          '${_cap(_the(second))} ${be(second)} $d $n ${plus ? 'more' : less}: '
              '$pa $op $d = $u.',
          'Both together: $pa + $u = $i.',
          '${frame(wl).$1} $i ${frame(wl).$2}',
        ],
        tooSmall: tooSmall,
        tooBig: tooBig,
      );
    default:
      final pa = r['a']!, pb = r['b']!;
      final wl = a['whole'] ?? 'whole';
      final one = a['a'] ?? '', two = a['b'] ?? '';
      String sent(int? v) => '$pa + $pb = ${v ?? '___'}';
      final big = math.max(pa, pb), small = math.min(pa, pb);
      return ProblemModel(
        unknown: wl,
        frame: frame(wl),
        choices: (last) => _cards(i, last, [(pa - pb).abs(), big]),
        mistakes: [(pa - pb).abs(), big],
        plate: (raw) {
          final v = shown(raw);
          return Plate(
            [
              [Seg(pa, 'a'), Seg(pb, 'b')],
              [Seg(i, 'w', open: v == null, label: lab(v))],
            ],
            [
              PlateKey('a', one, '$pa $n'),
              PlateKey('b', two, '$pb $n'),
              PlateKey('w', wl, val(v)),
            ],
            sent(v),
            v == i,
            pa + pb,
          );
        },
        hints: [
          'Look at the two bars, ${_the(one)} and ${_the(two)}. '
              'Which bar shows ${_theWhole(wl)}?',
          'Put ${_the(one)} and ${_the(two)} end to end.',
          small <= 10
              ? 'Start at the bigger one, $big. Count on $small.'
              : 'Start at the bigger one, $big. Jump on ${_jumps(small)}.',
        ],
        steps: [
          '${_cap(_the(one))} and ${_the(two)} are the parts.',
          'Start at the bigger part, $big.',
          '$pa + $pb = $i.',
          '${frame(wl).$1} $i ${frame(wl).$2}',
        ],
        tooSmall: tooSmall,
        tooBig: tooBig,
      );
  }
}

// ── the mayor's house lines (the demo's `pa`, `ha`, `ga`, `_a`) ──

(String, String) houseFrame(Problem e) => e.counts
    ? ('The ${e.wholeLabel} ${hasHave(e.wholeLabel)}', '${e.unit}.')
    : ('The ${e.wholeLabel} ${isAre(e.wholeLabel)}', '${e.unit} tall.');

/// Point 14 (Ashutosh, 24 Dec): after a right answer, the question's
/// answer sentence (its [frame], doc 3) with "Therefore," in front:
/// "Therefore, the wall is 45 blocks tall."
/// The cheers a right answer gets before its "Therefore…" line, in turn
/// (Julia's feedback, 29 Dec: "Yippee" or "Let's go").
/// How long the town's rest lasts before the day can go on (Hard, 30
/// Dec: going Home and straight back in skipped it).
const restFor = Duration(minutes: 30);

const rightCheers = ['Yippee!', 'You got it!', 'Let’s go!', 'Yes!'];

String thereforeLine((String, String) frame, int answer) =>
    'Therefore, ${frame.$1[0].toLowerCase()}${frame.$1.substring(1)} '
    '${withCommas(answer)} ${frame.$2}';

String houseSentence(Problem e, int? v) =>
    '${e.parts[0].value} + ${e.parts[1].value} = ${v ?? '___'}';

String wholeOrPart(Problem e) =>
    'Is the ${e.parts[1].value} ${e.unit} ${e.parts[1].label} the whole, or a part?';

List<String> houseHints(Problem e) {
  final t = e.parts[0], n = e.parts[1];
  return [
    'Look at the two bars, the ${t.label} and the ${n.label}. Which bar shows ${_theWhole(e.wholeLabel)}?',
    'In the bond, ${t.value} and ${n.value} are the parts. What goes in the top circle for the ${e.wholeLabel}?',
    'Put the ${t.label} and the ${n.label} end to end. '
        '${e.counts ? 'How many ${e.unit} is that?' : 'How tall is that?'}',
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

/// The worked steps the design docs set for [e] (doc 3, "Worked steps:
/// the words for each type"): the opening lines, each sum split (bands
/// A–B by the small-step tables, C–D a place at a time), then
/// [sentence], the answer. The two "from … up to …" lines are for A–B.
List<WorkStep> workedSteps(Problem e, String sentence) {
  final r = e.slots, u = e.unit, a = e.bars;
  final small = e.band == 'A' || e.band == 'B';
  String isOf(String? label, int v) {
    final s = label ?? '';
    return '${_cap(_the(s))} ${e.counts ? hasHave(s) : isAre(s)} ${withCommas(v)} $u';
  }

  List<WorkStep> split(Sum s, {bool gap = false}) {
    final out = small ? smallSteps(s, gap: gap) : placeSteps(s);
    return out.isEmpty
        ? [WorkStep(s.text, answer: s.value, sum: s, count: sumBlocks(s))]
        : out;
  }

  final List<WorkStep> lines;
  switch (e.family) {
    case 'PM':
      final w = r['w'] ?? r['whole']!, pa = r['a']!;
      lines = [
        WorkStep('${isOf(a['w'] ?? a['whole'] ?? 'whole', w)} in all.'),
        WorkStep('${isOf(a['a'] ?? 'part', pa)}.'),
        ...split(Sum(w, pa, plus: false)),
      ];
    case 'CMm' || 'CMl' || 'CTm' || 'CTl':
      final pa = r['a']!, d = r['d']!;
      final plus = e.family.endsWith('m');
      final second = Sum(pa, d, plus: plus);
      lines = [
        WorkStep('${isOf(a['a'], pa)}.'),
        WorkStep(
          '${isOf(a['b'], d)} ${plus ? 'more' : (e.counts ? 'fewer' : 'less')}.',
        ),
        ...split(second),
        if (e.family.startsWith('CT')) ...[
          const WorkStep('Now put both together.'),
          ...split(Sum(pa, second.value, plus: true)),
        ],
      ];
    case 'CE':
      final pa = r['a']!, pb = r['b']!;
      lines = [
        WorkStep('${isOf(a['a'], pa)}. ${isOf(a['b'], pb)}.'),
        if (small) WorkStep('The gap is from $pb up to $pa.'),
        ...split(Sum(pa, pb, plus: false), gap: true),
      ];
    default:
      final pa = r['a']!, pb = r['b']!;
      final big = math.max(pa, pb);
      lines = [
        WorkStep('${isOf(a['a'], pa)}. ${isOf(a['b'], pb)}.'),
        WorkStep(
          pa == pb
              ? 'Start at ${withCommas(pa)}.'
              : 'Start at the bigger one, ${withCommas(big)}.',
        ),
        ...split(Sum(pa, pb, plus: true)),
      ];
  }
  return [...lines, WorkStep(sentence)];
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
  /// QST-22: the question bank these problems came from.
  String bankVersion = '';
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
