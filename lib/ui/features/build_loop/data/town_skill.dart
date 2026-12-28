import 'town_content.dart';

// How hard the town's questions are, for one child. The school grade says
// where a child starts, and no child goes above it (point 17,
// D-2026-12-24-19) (a band, A to D); from there their own answers move each
// kind of question by itself, so a child quick at adding is not held back
// by comparing. The child is never told, and no grown-up's screen shows
// it: nothing here is a score to look at (SKL-02, PAR-03).
//
// PROVISIONAL, for Julia: the numbers below are Key's proposal. They
// follow the lesson's own rule in spirit (scoring.yaml move_up: several
// clean solves, over more than one sitting), shortened for the town's
// smaller questions.

const bandOrder = ['A', 'B', 'C', 'D'];

/// Moving up: this many of the last [window] right first time with no
/// help asked, the latest among them, over at least [daysNeeded] days.
const window = 5, cleanNeeded = 4, daysNeeded = 2;

/// Worked through together this many times in a day: the next question of
/// that kind comes from the band below, once, then back.
const taughtToEase = 2;

/// After moving up, this many clean answers among the new band's smaller
/// numbers first: the step between two bands can be a big one.
const gentleFor = 2;

/// The kind of question a family of bar models practises.
String skillOf(String family) => switch (family) {
  'PW' => 'add',
  'PM' => 'take',
  'CTm' || 'CTl' => 'two-step',
  _ => 'compare',
};

String _higher(String a, String b) =>
    bandOrder.indexOf(a) >= bandOrder.indexOf(b) ? a : b;

String _lower(String a, String b) => _higher(a, b) == a ? b : a;

class _Skill {
  _Skill(this.band);
  String band;
  final recent = <({bool clean, String day})>[];
  int taught = 0;
  String taughtDay = '';
  bool ease = false;
  int gentle = 0;

  /// Kindergarten: this kind has moved past numbers up to 10.
  bool pastTen = false;
}

class TownSkills {
  TownSkills(
    this.start, {
    String? top,
    this.fiveInARow = false,
    this.tenFirst = false,
  }) : top = top == null ? bandOrder.last : _higher(top, start);

  /// The band the child starts from. A child is never served below it
  /// but for a single easier question.
  final String start;

  /// The highest band a child is ever served: their school grade's
  /// (point 17), never below [start]. Null: D.
  final String top;

  /// QST-11: in bands A–B, moving up also needs the last [window]
  /// answers all right first time, in a row.
  final bool fiveInARow;

  /// Kindergarten (point 17): band A, numbers up to 10 first.
  final bool tenFirst;
  final _skills = <String, _Skill>{};

  /// The age's band [kept] skills were worked out from: for a visit when
  /// the child's age can't be read.
  static String? startOf(Object? kept) {
    if (kept is! List) return null;
    for (final j in kept.whereType<Map>()) {
      if (bandOrder.contains(j['from'])) return j['from'] as String;
    }
    return null;
  }

  String _skill(PieceDef def) => skillOf(def.band(start).family ?? def.family);

  String _bandOf(_Skill? s) =>
      s == null ? start : _lower(_higher(s.band, start), top);

  /// The band [def]'s next question comes from; [gentle]: from its
  /// smaller numbers.
  ({String band, bool gentle}) next(PieceDef def) {
    final s = _skills[_skill(def)];
    final band = _bandOf(s);
    if (s != null && s.ease) {
      final i = bandOrder.indexOf(band);
      if (i > 0) return (band: bandOrder[i - 1], gentle: false);
    }
    return (band: band, gentle: (s?.gentle ?? 0) > 0);
  }

  /// [def]'s question, served from [band], is done. [outcome] as the
  /// session log has it: clean, fixed or taught.
  void record(
    PieceDef def,
    String band, {
    required String outcome,
    required int hints,
    required String day,
  }) {
    final s = _skills.putIfAbsent(_skill(def), () => _Skill(start));
    s.band = _bandOf(s);
    if (band != s.band) {
      // the one easier question: it says nothing about the child's own
      // band, and the next is back there
      s.ease = false;
      return;
    }
    final clean = outcome == 'clean' && hints == 0;
    s.recent.add((clean: clean, day: day));
    if (s.recent.length > window) s.recent.removeAt(0);
    if (clean && s.gentle > 0) s.gentle--;
    if (outcome == 'taught') {
      s
        ..taught = s.taughtDay == day ? s.taught + 1 : 1
        ..taughtDay = day;
      if (s.taught >= taughtToEase) {
        s
          ..ease = s.band != bandOrder.first
          ..taught = 0;
      }
    }
    final i = bandOrder.indexOf(s.band);
    final needed = fiveInARow && (s.band == 'A' || s.band == 'B')
        ? window
        : cleanNeeded;
    final ready =
        clean &&
        s.recent.length == window &&
        s.recent.where((r) => r.clean).length >= needed &&
        {for (final r in s.recent) r.day}.length >= daysNeeded;
    // at the top band, Kindergarten's "move up" is from 10 to 20
    if (ready && tenFirst) s.pastTen = true;
    if (ready && i < bandOrder.indexOf(top)) {
      s
        ..band = bandOrder[i + 1]
        ..recent.clear()
        ..taught = 0
        ..ease = false
        ..gentle = gentleFor;
    }
  }

  /// QST-12: [def]'s last answer was right, but the sum the child said
  /// they did doesn't fit: it counts as an answer without the method, not
  /// as right alone.
  void withoutMethod(PieceDef def) {
    final s = _skills[_skill(def)];
    if (s == null || s.recent.isEmpty || !s.recent.last.clean) return;
    s.recent.last = (clean: false, day: s.recent.last.day);
  }

  /// QST-28 (6.8.1): [def]'s kind is secure: its last 3 answers right
  /// first time without help, over at least 2 days.
  bool secure(PieceDef def) {
    final s = _skills[_skill(def)];
    if (s == null || s.recent.length < 3) return false;
    final last = s.recent.sublist(s.recent.length - 3);
    return last.every((r) => r.clean) &&
        {for (final r in last) r.day}.length >= 2;
  }

  /// The kinds of question a child is followed on.
  static const kinds = ['add', 'take', 'two-step', 'compare'];

  /// Where to start, from the welcome basket and how it felt: [step] 1 is
  /// a band up, never above [top]; -1 is smaller numbers first, never
  /// below the start. Only for kinds nothing is known of yet.
  void nudge(int step) {
    if (step == 0) return;
    final i = bandOrder.indexOf(start);
    for (final k in kinds) {
      if (_skills.containsKey(k)) continue;
      if (step > 0) {
        if (i < 0 || i >= bandOrder.indexOf(top)) return;
        _skills[k] = _Skill(bandOrder[i + 1]);
      } else {
        _skills[k] = _Skill(start)..gentle = gentleFor;
      }
    }
  }

  /// Kindergarten (point 17): numbers up to 10, until each kind band A
  /// asks (adding, taking away, comparing) has moved up as a child moves
  /// up a band; then band A's numbers up to 20.
  bool get upToTen =>
      tenFirst &&
      !const [
        'add',
        'take',
        'compare',
      ].every((k) => _skills[k]?.pastTen ?? false);

  /// Anything is known of this child yet.
  bool get any => _skills.isNotEmpty;

  /// To keep with the town: ids, counts and dates only.
  List<Map<String, Object?>> toJson() => [
    for (final MapEntry(:key, value: s) in _skills.entries)
      {
        'id': key,
        'from': start,
        'band': s.band,
        'recent': [
          for (final r in s.recent) {'clean': r.clean, 'day': r.day},
        ],
        'taught': s.taught,
        'taughtDay': s.taughtDay.isEmpty ? null : s.taughtDay,
        'ease': s.ease,
        'gentle': s.gentle,
        if (s.pastTen) 'pastTen': true,
      },
  ];

  /// Puts back what [toJson] kept; anything that does not read is left
  /// out. A band above [top] (an older save that climbed past the school
  /// grade) comes back down to it, and one worked out from a higher start
  /// than the child's (the grade or age put right since) to the start;
  /// the answers kept with it stay.
  void restore(Object? json) {
    if (json is! List) return;
    for (final j in json.whereType<Map>()) {
      final id = j['id'];
      var band = j['band'];
      if (id is! String || band is! String || !bandOrder.contains(band)) {
        continue;
      }
      if (bandOrder.indexOf('${j['from']}') > bandOrder.indexOf(start)) {
        band = _lower(band, start);
      }
      final s = _Skill(_lower(band, top));
      final recent = j['recent'];
      for (final r in recent is List ? recent.whereType<Map>() : <Map>[]) {
        final clean = r['clean'], day = r['day'];
        if (clean is bool && day is String) {
          s.recent.add((clean: clean, day: day));
        }
      }
      while (s.recent.length > window) {
        s.recent.removeAt(0);
      }
      int count(Object? v) => v is num ? v.toInt().clamp(0, 9) : 0;
      s
        ..taught = count(j['taught'])
        ..taughtDay = j['taughtDay'] is String ? j['taughtDay'] as String : ''
        ..ease = j['ease'] == true
        ..gentle = count(j['gentle'])
        ..pastTen = j['pastTen'] == true;
      _skills[id] = s;
    }
  }
}
