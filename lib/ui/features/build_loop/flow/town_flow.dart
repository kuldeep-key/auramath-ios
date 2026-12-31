import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../data/repositories/town_repository.dart';
import '../../../../data/services/sound_effects.dart';
import '../../../../data/services/voice.dart' show townVoiceOf;
import '../../../core/motion/motion.dart';
import '../data/town_content.dart';
import '../data/job_items.dart';
import '../data/town_jobs.dart';
import '../data/town_names.dart';
import '../data/town_skill.dart';
import '../data/practice_actions.dart';
import '../data/puzzle_items.dart';
import '../data/side_lessons.dart';
import '../data/story_rules.dart';
import '../data/town_mistakes.dart';
import '../data/town_spec.dart';
import '../data/worked_steps.dart' show withCommas;
import '../game/build_site.dart';
import '../game/gfx.dart';
import '../game/house_sprite.dart';
import '../game/town_game.dart';
import '../game/town_world.dart';
import '../ui/build_stage.dart';
import '../ui/count_board.dart';
import '../ui/job_round_sheet.dart';
import '../ui/mayor_card_sheet.dart';
import '../ui/name_town_sheet.dart';
import '../ui/sheets.dart';
import '../ui/site_check.dart';
import 'town_ui.dart';

// The town's story, start to sunset — a straight port of the v5 demo's
// flow. The new mayor arrives, builds their house piece by piece (each
// piece a bar-model problem; the answer is the size it's built at, right
// or wrong), then chooses what to build next from the catalogue and
// places it on the map, until the day ends.

/// Thrown through an awaited step when the child taps Back and leaves.
class LeftBuild implements Exception {}

class TownState {
  final built = <String>{};
  final onMap = <String>{};
  final explored = <String>{'R0'};
  int buildsDone = 0;
  int problemsTried = 0;
}

class TownFlow {
  TownFlow({
    required this.game,
    required this.ui,
    required this.content,
    required this.band,
    required this.onLeaveTown,
    this.grade,
    this.kindergarten = false,
    this.townIsHome = false,
    this.dayLength = const Duration(minutes: 30),
    this.pickLook,
    this.mayorFace,
    this.restHalfway = false,
    this.buyLand = false,
    this.firstDay = false,
    this.offPiece = true,
    this.tryCheck,
    this.startInTown = false,
    this.saved,
    this.onSave,
    this.valley,
    this.visiting = false,
    DateTime Function()? now,
    math.Random? random,
  }) : _random = random ?? math.Random(),
       _now = now ?? DateTime.now;

  final TownGame game;
  final TownUi ui;
  final TownContent content;

  /// The band the child's school grade gives, A–D: where their questions start
  /// ([skills] moves them from there), and whether answers are cards (A–B)
  /// or typed (C–D).
  final String band;
  final VoidCallback onLeaveTown;

  /// The child's school grade as a band (1st–4th grade are A–D, point
  /// 17); null: [band]. No question, the "Tricky one"'s included, goes
  /// above it.
  final String? grade;

  /// Kindergarten (point 17): band A, numbers up to 10 first
  /// ([TownSkills.upToTen]).
  final bool kindergarten;

  /// The town is the app's home: leaving it is the grown-ups' way to the
  /// Family area, and is named so.
  final bool townIsHome;
  final Duration dayLength;

  /// Opens the look picker and waits for it to close (the demo's mayor
  /// maker comes after the welcome, before the town's name). Null: none.
  final Future<void> Function()? pickLook;

  /// The mayor's look, drawn at a size, for the mayor card (null: none).
  final Widget Function(double size)? mayorFace;

  /// The day in two sittings (the v5 demo): halfway through, at a quiet
  /// moment, the child rests and comes back later to finish the day.
  final bool restHalfway;

  /// New land is bought (the v5 demo): when its turn comes it is for
  /// sale, for coins and three tricky questions, instead of opening.
  final bool buyLand;

  /// After the house, the demo's first day: the welcome basket, how it
  /// felt, Ollie's post and Maria's garden.
  final bool firstDay;

  /// What land costs, in coins (the demo's 25). Never shown as a number
  /// to the child (BLD-10): the fox says whether there are enough.
  static const landPrice = 25;

  /// Lands whose turn has come but are not bought yet.
  Set<String> get forSale => buyLand
      ? content.openLands(state.built).difference(state.explored)
      : const {};
  final _saleTold = <String>{};

  /// For trying a site check out: carts, pegs or planks. It then comes
  /// before the roof of the mayor's house (which otherwise has none).
  final String? tryCheck;

  /// A wrong answer still builds the piece, at the wrong size.
  final bool offPiece;

  /// For trying things out: a new town opens with the mayor's house built.
  final bool startInTown;

  /// The town as last saved (TownRepository), to carry on from; null is a
  /// new town.
  final Map<String, Object?>? saved;

  /// Called with the town to keep, whenever something worth keeping
  /// happens: a piece built, a build placed, seeds earned, night falling.
  final void Function(Map<String, Object?> state)? onSave;

  /// The valley this week, from the server (the neighbour towns' stars).
  final Future<Valley?> Function()? valley;

  /// A grown-up looking in from the Family area: the town as it stands,
  /// to look round. No story, no builds, no clock, and nothing is kept,
  /// so looking can never change the child's town.
  final bool visiting;
  final math.Random _random;
  final DateTime Function() _now;

  TownWorld get town => game.town;
  BuildSite get site => game.site;

  late final session = TownSession()..bankVersion = content.bankVersion;
  final state = TownState();

  /// How hard each kind of question is for this child. Kept with the town;
  /// told to nobody.
  late final skills = TownSkills(
    band,
    top: grade ?? band,
    fiveInARow: ui.spec.answerCards,
    tenFirst: kindergarten,
  );
  double safeTop = 0, safeBottom = 0;

  bool get tiles => band == 'A' || band == 'B';

  final _clock = Stopwatch();
  int _playedBefore = 0; // ms played today before this visit

  /// The day this visit belongs to: the day the town was opened. What is
  /// kept (time played, night) is kept under it, so a town still open
  /// after midnight never marks tomorrow as played, or as night.
  String? _day;
  int _dayChecks = 0;
  bool _dayTold = false;

  /// A new day has begun while the town stood open (set by the screen,
  /// which opens the town afresh: a new morning).
  VoidCallback? onNewDay;
  bool _night = false;

  /// Today's rest has been taken (or is being taken).
  bool _rested = false;

  /// When today's rest began; null with no rest taken.
  DateTime? _restedAt;

  /// The deeds on the Level road, for good (house, post, garden, home,
  /// land, night).
  final deeds = <String>{};

  /// The deeds as the road shows them: those kept, and what the town
  /// itself says was done (a town from before the road).
  Set<String> get roadDeeds => {
    ...deeds,
    if (state.built.contains('B01')) 'house',
    if (state.built.any((b) => b.startsWith('B02'))) 'home',
    if (state.explored.length > 1) 'land',
  };

  void _deed(String id) {
    if (deeds.add(id)) ui.change();
  }

  /// Today's jobs ticked off.
  final _jobsDone = <String>{};

  /// The town's day: 1 on the first day the child came, and on.
  int get townDay => math.max(1, visits.length);

  /// Buying land is a job only while some is for sale.
  List<TownJob> get jobsToday => [
    for (final j in jobsForDay(townDay))
      if (j.id != 'land' || forSale.isNotEmpty || _jobsDone.contains('land')) j,
    // QST-19: the puzzle job, with the flag
    if (ui.spec.newActivities && townDay >= puzzleJob.fromDay) puzzleJob,
  ];
  Set<String> get jobsDone => {..._jobsDone};
  bool _introSeen = false;

  /// The picked sign's id, or [ownTownId]; null before a name is chosen
  /// (and for a town from before names: Sunny Meadow).
  String? _townId;

  /// A name the child typed: kept on this phone only, never sent.
  String? _ownName;

  String get townName =>
      (_townId == ownTownId ? _ownName : townNameOf(_townId)) ??
      defaultTownName;
  final _builds = <({String id, int at})>[]; // every build finished
  final _builtIds = <String>[]; // today's
  HouseSpec? _savedHouse; // a house part-built on an earlier visit
  int _savedPieces = 0;
  int _lastSave = 0;
  bool _started = false;
  bool _signsTalk = false; // Q
  bool _busy = false; // em
  bool _freePlay = false; // tm
  String _menuTab = 'homes';
  final visits = <DateTime>[];
  double _zp = 0;
  bool _houseDrawn = false; // Gp
  bool _disposed = false;

  VoidCallback? _onPlotTap;

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  /// [wait], and longer while the line just said is still being read: a
  /// card that closes by itself never cuts its line off (Hard, 30 Dec).
  Future<void> heard(int ms) => ui.spoken(min: ms);

  void dispose() {
    if (_started) save();
    _restageTimer?.cancel();
    _placeHint?.cancel();
    _disposed = true;
  }

  Duration get _played =>
      Duration(milliseconds: _playedBefore) + _clock.elapsed;

  /// The app has gone to the background: town time stops with it.
  void pause() => _clock.stop();

  /// The app is back: town time runs on, and a new day is noticed.
  void resume() {
    if (!_started || _disposed) return;
    if (!ui.resting) _clock.start();
    checkDay();
  }

  /// Tells the screen, once, that a new day has begun since the town was
  /// opened; at a quiet moment only (night, or the map with nothing in
  /// hand), never in the middle of a build or a choice.
  void checkDay() {
    final day = _day;
    if (day == null || _dayTold || _disposed || onNewDay == null) return;
    if (_ymd(_now()) == day) return;
    final quiet =
        ui.goodnight ||
        (_freePlay && !_busy && !ui.building && !ui.sheetOpen && !ui.placeBar);
    if (!quiet) return;
    _dayTold = true;
    onNewDay!();
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// For a look round on a phone that has played today already: the day
  /// starts again, so the town stays up.
  @visibleForTesting
  void startDayAfresh() => _playedBefore = 0;

  String _buildLabel(String id) =>
      id == 'B01' ? 'The mayor’s house' : content.item(id).name;

  // ── keeping the town ──

  /// The town as a document to keep (the server checks the same shape:
  /// ids, sizes, counts and dates only).
  Map<String, Object?> snapshot() {
    final h = site.visible || _houseDrawn && !state.built.contains('B01')
        ? site.built
        : null;
    final done = state.built.contains('B01');
    return {
      'v': 1,
      'savedAt': _now().millisecondsSinceEpoch,
      'introSeen': _introSeen,
      if (_townId != null) 'town': _townId,
      // the phone's copy only: the repository leaves it out when sending
      if (_townId == ownTownId && _ownName != null) 'ownName': _ownName,
      'seeds': session.seeds,
      'growth': ui.growth,
      'house': !done && _houseAt == 0 && _savedPieces == 0
          ? null
          : {
              'walls': done ? _doneHouse.walls : h?.walls ?? _savedHouse?.walls,
              'roof': done ? _doneHouse.roof : h?.roof ?? _savedHouse?.roof,
              'chimneyTop': done
                  ? _doneHouse.chimneyTop
                  : h?.chimneyTop ?? _savedHouse?.chimneyTop,
              'pieces': done ? 3 : math.max(_houseAt, _savedPieces),
              'done': done,
            },
      'placed': [
        for (final p in town.placed)
          {
            'id': p.id,
            'i': p.i,
            'j': p.j,
            'stage': p.stage,
            'done': p.done,
            if (p.size > 1) 'size': p.size,
            // a crop: how far grown, in thousandths of a stage (2000 is
            // ready), and how many times picked
            if (p.crop != null) ...{
              'crop': (p.crop! * 1000).round().clamp(0, 2000),
              'picked': p.picked,
            },
          },
      ],
      'builds': [
        for (final b in _builds) {'id': b.id, 'at': b.at},
      ],
      'explored': state.explored.toList(),
      if (deeds.isNotEmpty) 'deeds': deeds.toList(),
      if (town.roads.isNotEmpty)
        'roads': [
          for (final (i, j) in town.roads) [i, j],
        ],
      if (town.cleared.isNotEmpty)
        'cleared': [
          for (final (i, j) in town.cleared) [i, j],
        ],
      if (skills.any) 'skills': skills.toJson(),
      'visits': [for (final v in visits) _ymd(v)],
      'day': {
        'date': _day ?? _ymd(_now()),
        'playedMs': math.min(_played.inMilliseconds, 86400000),
        'night': _night,
        if (_rested) 'rested': true,
        if (_restedAt case final t?) 'restedAt': t.millisecondsSinceEpoch,
        if (_jobsDone.isNotEmpty) 'jobs': _jobsDone.toList(),
        'built': _builtIds,
        if (_trickyOffers > 0) 'tricky': _trickyOffers,
        if (_trickyOn != null) 'trickyOn': _trickyOn,
      },
      'log': [
        for (final l in session.log)
          {
            'id': l.id,
            'answer': l.answer,
            'tries': l.tries,
            'hints': l.hintsAsked,
            'outcome': l.outcome,
          },
      ],
      'checks': [
        for (final c in session.checks)
          {
            'id': c.id,
            'format': c.format,
            'tries': c.tries,
            'outcome': c.outcome,
          },
      ],
      'strategies': _strategies,
      'wholeOrPart': _wholeOrPart,
      'plays': _plays,
      'askedWhy': _askedWhy,
    };
  }

  HouseSpec _doneHouse = const HouseSpec(
    walls: 3,
    roof: 3,
    chimneyTop: 2,
    done: true,
  );

  void save() {
    if (visiting) return;
    _lastSave = _clock.elapsedMilliseconds;
    onSave?.call(snapshot());
  }

  /// Puts the town back as [saved] has it. Anything that does not read is
  /// left as new: a town that opens beats one that refuses to.
  void _restore(Map<String, Object?> j) {
    T? at<T>(Object? v) => v is T ? v : null;
    double? num_(Object? v) => v is num ? v.toDouble() : null;
    _introSeen = j['introSeen'] == true;
    _townId = at<String>(j['town']);
    _ownName = at<String>(j['ownName']);
    ui.townName = townName;
    session.seeds = at<num>(j['seeds'])?.toInt() ?? 0;
    ui.seeds = session.seeds;
    for (final v in at<List>(j['visits']) ?? const []) {
      final d = v is String ? DateTime.tryParse(v) : null;
      if (d != null) visits.add(DateTime(d.year, d.month, d.day));
    }
    state.explored.addAll((at<List>(j['explored']) ?? const []).whereType());
    deeds.addAll((at<List>(j['deeds']) ?? const []).whereType<String>());

    for (final b in (at<List>(j['builds']) ?? const []).whereType<Map>()) {
      final id = b['id'], when = b['at'];
      if (id is String && when is num) {
        _builds.add((id: id, at: when.toInt()));
        state.built.add(id);
      }
    }
    state.buildsDone = _builds.length;
    skills.restore(j['skills']);
    final house = at<Map>(j['house']);
    if (house != null) {
      final spec = HouseSpec(
        walls: num_(house['walls']),
        roof: num_(house['roof']),
        chimneyTop: num_(house['chimneyTop']),
        done: house['done'] == true,
      );
      if (spec.done) {
        _doneHouse = spec;
        state.built.add('B01');
      } else {
        _savedHouse = spec;
        _savedPieces = (at<num>(house['pieces'])?.toInt() ?? 0).clamp(0, 3);
      }
    }
    void put(Map p, CatalogItem item, ({int i, int j}) spot) {
      final id = item.id;
      final placed = town.addPlaced(
        id,
        item.art,
        spot.i,
        spot.j,
        item.tilesW,
        item.tilesH,
      );
      final pieces = content.piecesOf(id);
      placed
        ..stage = at<num>(p['stage'])?.toInt() ?? 0
        ..done = p['done'] == true
        ..size = (at<num>(p['size'])?.toInt() ?? 1).clamp(1, 3)
        ..pieces = pieces.length;
      final stageArt = placed.stage > 0 && placed.stage <= pieces.length
          ? _art(item.art, pieces[placed.stage - 1].id)
          : '';
      placed.sprite = placed.done
          ? 'cat-${item.art}'
          : game.sprites.has(stageArt)
          ? stageArt
          : 'cat-${item.art}-site';
      if (placed.done) {
        state.built.add(id);
        // a finished patch is growing: from where it was, or new sprouts
        // in a town saved before crops grew
        if (content.cropOf(id) != null) {
          placed
            ..crop = ((at<num>(p['crop']) ?? 0) / 1000).clamp(0, 2).toDouble()
            ..picked = (at<num>(p['picked'])?.toInt() ?? 0).clamp(0, 100000);
        }
      } else {
        state.onMap.add(id);
      }
      game.sprites.loadBuilding(item.art);
    }

    // Every build that still fits where it was saved goes down first. One
    // saved where the town has since laid a lane is moved after them, to
    // the nearest free ground (and kept there from the next save): moved
    // any earlier, it could take the place of a build that was never in
    // the way.
    final moved = <(Map, CatalogItem, ({int i, int j}))>[];
    for (final r in (at<List>(j['roads']) ?? const []).whereType<List>()) {
      if (r case [final num i, final num j]) {
        town.roads.add((i.toInt(), j.toInt()));
      }
    }
    town.clearWild([
      for (final c in (at<List>(j['cleared']) ?? const []).whereType<List>())
        if (c case [final num i, final num j]) (i.toInt(), j.toInt()),
    ]);
    for (final p in (at<List>(j['placed']) ?? const []).whereType<Map>()) {
      final id = p['id'], i = p['i'], jj = p['j'];
      if (id is! String || i is! num || jj is! num) continue;
      final CatalogItem item;
      try {
        item = content.item(id);
      } on StateError {
        continue; // a build this app no longer has
      }
      final spot = (i: i.toInt(), j: jj.toInt());
      if (town.fits(spot.i, spot.j, item.tilesW, item.tilesH)) {
        put(p, item, spot);
      } else {
        moved.add((p, item, spot));
      }
    }
    for (final (p, item, spot) in moved) {
      put(
        p,
        item,
        town.nearestFit(spot.i, spot.j, item.tilesW, item.tilesH) ?? spot,
      );
    }
    // today's own: how long played, night, the report
    final day = at<Map>(j['day']);
    if (day != null && day['date'] == _ymd(_now())) {
      _playedBefore = at<num>(day['playedMs'])?.toInt() ?? 0;
      _night = day['night'] == true;
      _rested = day['rested'] == true;
      if (at<num>(day['restedAt']) case final ms?) {
        _restedAt = DateTime.fromMillisecondsSinceEpoch(ms.toInt());
      }
      _jobsDone.addAll((at<List>(day['jobs']) ?? const []).whereType());
      _builtIds.addAll((at<List>(day['built']) ?? const []).whereType());
      _trickyOffers = (at<num>(day['tricky'])?.toInt() ?? 0).clamp(0, 3);
      if (!_night) _trickyOn = at<String>(day['trickyOn']);
      for (final l in (at<List>(j['log']) ?? const []).whereType<Map>()) {
        final id = l['id'];
        if (id is! String) continue;
        session.log.add(
          PieceLog(id, at<num>(l['answer'])?.toInt() ?? 0)
            ..tries.addAll((at<List>(l['tries']) ?? const []).whereType())
            ..hintsAsked = at<num>(l['hints'])?.toInt() ?? 0
            ..outcome = at<String>(l['outcome']),
        );
      }
      for (final c in (at<List>(j['checks']) ?? const []).whereType<Map>()) {
        final id = c['id'], format = c['format'];
        if (id is! String || format is! String) continue;
        session.checks.add(
          SiteCheckLog(id, format)
            ..tries.addAll((at<List>(c['tries']) ?? const []).whereType())
            ..outcome = at<String>(c['outcome']) ?? 'clean',
        );
      }
      _strategies.addAll((at<List>(j['strategies']) ?? const []).whereType());
      _wholeOrPart.addAll((at<List>(j['wholeOrPart']) ?? const []).whereType());
    }
    _plays = at<num>(j['plays'])?.toInt() ?? 0;
    _askedWhy = j['askedWhy'] == true;
  }

  // ── wiring from the screen ──

  /// Called once the kit art has decoded.
  void kitReady() {
    if (!_houseDrawn) town.drawHouse(null, site: false);
  }

  /// A tap on the map that wasn't a drag.
  void tapMap(Offset p) {
    if (visiting) return;
    // the fox is asking: the map waits for the answer (a second card over
    // the first would lose it, and the story with it)
    if (_foxAsking) return;
    // the "Tricky one" stands over its building: the bubble takes the tap
    if (town.jobPinAt(p) == _trickyPin) {
      _only(_trickyAsk);
      return;
    }
    final hit = town.placedAt(p);
    final pin = hit == null ? town.jobPinAt(p) : null;
    if (pin != null) {
      // a job's pin (a build under the finger comes first)
      final job = jobsToday.where((j) => j.id == pin).firstOrNull;
      if (job != null) _only(() => _startJob(job));
    } else if (hit != null) {
      _tapPlaced(hit);
    } else if (town.pokeCow(p)) {
      // a cow woken, or just saying hello
      AuraHaptics.tap();
    } else if (town.hitsPlot(p)) {
      final f = _onPlotTap;
      _onPlotTap = null;
      if (f != null) {
        f();
      } else if (state.built.contains('B01') && !visiting) {
        // the mayor's house tells about itself, as every other build does
        // (Hard, 30 Dec: a tap on it did nothing)
        _only(_mayorHouseCard);
      }
    } else {
      final r = town.badgeAt(p);
      if (r != null) _tapSign(r);
    }
  }

  /// A tap on [land]'s sign, as a child's finger would (for tests).
  @visibleForTesting
  Future<void> tapSignOf(String land) =>
      _tapSign(regions.firstWhere((r) => r.land == land));

  /// The fox's card has buttons up: something waits on the answer.
  bool get _foxAsking => ui.helper?.buttons.isNotEmpty ?? false;

  Future<void> _tapSign(Region r) async {
    if (!_signsTalk || _busy || _foxAsking) return;
    if (forSale.contains(r.land)) {
      _signsTalk = false;
      await _only(() => _buyLand(r));
      _signsTalk = true;
      return;
    }
    _signsTalk = false;
    await ui.ask(_signLine(r), const [HelperBtn('OK', BtnKind.yellow)]);
    ui.hideHelper();
    _signsTalk = true;
  }

  String _signLine(Region r) {
    final land = r.land;
    if (land == null) {
      // there is nothing to build there: no promise that it will open
      return 'That’s ${r.name}! We build in other parts of the valley.';
    }
    if (state.explored.contains(land)) {
      return 'That’s ${r.name}! ${_canBuild(land)}';
    }
    final next = firstBefore(land);
    return next == null
        ? 'That’s ${r.name}! Nobody has explored it yet.'
        : 'That’s ${r.name}! Finish the ${next.toLowerCase()} first. Then we can explore.';
  }

  /// "Now you can build the barn and the orchard."
  String _canBuild(String land) {
    final names = [
      for (final e in content.catalog)
        if (e.region == land) 'the ${e.name.toLowerCase()}',
    ];
    final list = names.length < 2
        ? names.join()
        : '${names.take(names.length - 1).join(', ')} and ${names.last}';
    return 'Now you can build $list.';
  }

  /// The first build still to finish before [land] opens, by name.
  String? firstBefore(String land) {
    for (final l in TownContent.lands) {
      if (l == land) break;
      for (final e in content.catalog) {
        if (e.region == l && !state.built.contains(e.id)) {
          return e.id == 'B01' ? 'mayor’s house' : e.name;
        }
      }
    }
    return null;
  }

  /// A land whose turn has come opens: the camera goes to its sign, the
  /// sign changes, and the fox says what can be built now.
  Future<void> _openLands() async {
    if (buyLand) {
      // its turn has come: for sale, and the fox shows where
      for (final land in forSale.difference(_saleTold)) {
        _saleTold.add(land);
        final r = regions.where((r) => r.land == land).firstOrNull;
        if (r == null) continue;
        await town.lookAt(r.ai, r.aj, 1, 1, toScale: 1.4, fy: 0.45, ms: 900);
        final line =
            'There’s land for sale: ${r.name}! Tap its sign to buy it.';
        ui.say(line);
        await ui.ask(line, const [HelperBtn('Yay!', BtnKind.yellow)]);
        ui.hideHelper();
      }
      return;
    }
    final fresh = content.openLands(state.built).difference(state.explored);
    if (fresh.isEmpty) return;
    state.explored.addAll(fresh);
    save();
    for (final land in fresh) {
      final r = regions.where((r) => r.land == land).firstOrNull;
      if (r == null) continue;
      await town.lookAt(r.ai, r.aj, 1, 1, toScale: 1.4, fy: 0.45, ms: 900);
      town.openSigns(state.explored);
      await wait(700);
      final line = '${r.name} is open! ${_canBuild(land)}';
      ui.say(line);
      await ui.ask(line, const [HelperBtn('Yay!', BtnKind.yellow)]);
      ui.hideHelper();
    }
  }

  /// The pins over today's jobs: up to four still to do, in free play.
  void _syncPins() {
    final show =
        !visiting &&
        _freePlay &&
        !_busy &&
        !ui.sheetOpen &&
        !ui.building &&
        !ui.placeBar &&
        town.visible;
    town.jobPinsVisible = show;
    if (!show) return;
    final tricky = _trickyPlaced;
    final want = [
      for (final j in jobsToday)
        // no pin for the new family's house: it stood on empty ground by
        // the mayor's, a button on nothing (Vishal, 31 Dec: take it
        // away); it is still in the mayor's card
        if (!_jobsDone.contains(j.id) && j.id != 'land' && j.id != 'home') j,
    ].take(tricky == null ? 4 : 3).toList();
    final ids = [for (final p in town.jobPins) p.id];
    final wantIds = [
      if (tricky != null) _trickyPin,
      for (final j in want) j.id,
    ];
    if (ids.length == wantIds.length && wantIds.every(ids.contains)) {
      return;
    }
    town.jobPins = [
      // doc 6: "Tricky one" before the jobs, a star over its building
      if (tricky != null) (id: _trickyPin, icon: '⭐', at: town.over(tricky)),
      for (final j in want) (id: j.id, icon: j.icon, at: town.jobPlace(j.id)),
    ];
  }

  /// Every frame: what chrome shows depends on where the story is.
  void tick() {
    _syncPins();
    final onTown = town.visible;
    // in free play too: the demo sent the child back to the house by way
    // of its own home screen, which the app's Home has replaced
    final home = onTown && !ui.building && !ui.goodnight && !town.plotOnScreen;
    final tab = !visiting && _freePlay && onTown && !_busy && !ui.building;
    final zoom =
        onTown &&
        !ui.building &&
        !ui.grown &&
        !ui.sheetOpen &&
        !ui.placeBar &&
        !ui.goodnight &&
        ui.helper == null;
    final r = town.zoomRange;
    final up = _freePlay && !_busy;
    // someone looking in always has the way back
    final leave =
        visiting ||
        onTown && !_freePlay && !ui.building && !ui.goodnight && !ui.sheetOpen;
    if (home != ui.homeBtn ||
        leave != ui.leaveBtn ||
        tab != ui.tabBar ||
        zoom != ui.zoomCtl ||
        up != ui.zoomUp ||
        ui.zoomInDim != !r.zoomIn ||
        ui.zoomOutDim != !r.zoomOut) {
      ui
        ..homeBtn = home
        ..leaveBtn = leave
        ..tabBar = tab
        ..zoomCtl = zoom
        ..zoomUp = up
        ..zoomInDim = !r.zoomIn
        ..zoomOutDim = !r.zoomOut
        ..change();
    }
    // two fingers zoom the map at all times except during a build or under
    // a full-screen sheet (doc 1, Apoorv 21 Dec: "It should always work"):
    // so while placing, drawing a road, or with Bramble's card up too. The
    // keys follow [zoom], as the bars and cards sit where they would go
    town.zoomable =
        onTown && !ui.building && !ui.grown && !ui.sheetOpen && !ui.goodnight;
    // (a grown-up looking in sees the crops as they were left)
    town.cropsGrow = _started && !_night && !visiting;
    // a look at the date now and then (not every frame)
    if (++_dayChecks >= 90) {
      _dayChecks = 0;
      checkDay();
    }
    // time played is kept as it passes, so closing the app loses none
    if (_started && !_night && _clock.elapsedMilliseconds - _lastSave > 20000) {
      save();
    }
    final w = _washOn;
    if (w != null) _wash(w.$1, w.$2());
  }

  /// Where the house stands on the building site, under the top bar and
  /// above the question panel (the demo's `Xp`).
  void layoutSite() {
    if (site.done) return;
    final w = site.screen.width, h = site.screen.height;
    final top = safeTop + 10 + 52 + 34;
    // the panel's room is kept from the start of a build, before it has
    // opened and told its height: the pieces sit above the keys at once,
    // never under them and then moved up (Hard, 30 Dec)
    final panel = ui.panelOn || ui.building ? ui.panelHeight : 0.0;
    _zp = [_zp, panel, h * (h < 700 ? 0.6 : 0.58)].reduce(math.max);
    site.layout(
      cx: (178 + w) / 2,
      gy: h - _zp - 30,
      top: top,
      half: (w - 178) / 2 - 8,
    );
  }

  // ── arriving, and the tab bar ──

  /// Opens the town where the child left it: a new mayor is welcomed; a
  /// house part-built waits on its plot; a town already going carries on.
  void start() {
    if (_started) return;
    _started = true;
    final j = saved;
    if (j != null) {
      try {
        _restore(j);
      } on Object catch (e) {
        debugPrint('town not restored: $e');
      }
    }
    _grow();
    // a town from before the lands opened catches up with what stands
    if (!visiting && !buyLand) {
      state.explored.addAll(content.openLands(state.built));
    }
    // a town from before the road: what it has built says what it did
    if (state.built.contains('B01')) deeds.add('house');
    if (state.built.any((b) => b.startsWith('B02'))) deeds.add('home');
    if (state.explored.length > 1) deeds.add('land');
    town.openSigns(state.explored, animate: false);
    if (visiting) {
      // no counts for a grown-up: the signs keep their hammers only
      town.tagCounts = false;
      _look();
      return;
    }
    _day = _ymd(_now());
    _clock.start();
    _recordVisit();
    // a new town starts at Level 1, so its first new level has a morning
    if (_levelSeen == null && !state.built.contains('B01')) _seeLevel(1);
    if (state.built.contains('B01') || (j == null && startInTown)) {
      _houseDrawn = true;
      final spec = _doneHouse;
      game.kitReady.then((_) => town.drawHouse(spec, site: false));
      if (!state.built.contains('B01')) {
        // trying things out: the house as if built before today
        state.built.add('B01');
        _builds.add((id: 'B01', at: 0));
        state.buildsDone = _builds.length;
        _grow();
      }
      ui.change();
      _afterHouse(arriving: true);
    } else if (_savedPieces > 0) {
      _resumeHouse();
    } else if (_introSeen) {
      _toThePlot();
    } else {
      _arrive();
    }
    save();
  }

  // ── a grown-up looking in ──

  void _look() {
    _houseDrawn = true;
    final done = state.built.contains('B01');
    final spec = done
        ? _doneHouse
        : _savedPieces > 0
        ? _savedHouse
        : null;
    game.kitReady.then(
      (_) => town.drawHouse(spec, site: !done && spec != null),
    );
    ui.change();
  }

  /// A build's name; null for one this app no longer has.
  String? _nameOf(String id) {
    try {
      return _buildLabel(id);
    } on StateError {
      return null;
    }
  }

  /// What stands in the town, by name: finished, and still being built.
  /// Names only: nothing here counts or scores the child (PAR-03).
  ({List<String> built, List<String> building}) get made {
    final done = <String>{for (final b in _builds) b.id, ...state.built};
    return (
      built: [for (final id in done) ?_nameOf(id)],
      building: [
        if (!state.built.contains('B01') && _savedPieces > 0) ?_nameOf('B01'),
        for (final p in town.placed)
          if (!p.done) ?_nameOf(p.id),
      ],
    );
  }

  /// What a tap on the map lands on, in words, for someone looking in.
  String? nameAt(Offset p) {
    final hit = town.placedAt(p);
    if (hit != null) {
      final name = _nameOf(hit.id);
      if (name == null) return null;
      return hit.done ? name : '$name, still being built';
    }
    if (town.hitsPlot(p)) {
      final name = _buildLabel('B01');
      if (state.built.contains('B01')) return name;
      return _savedPieces > 0
          ? '$name, still being built'
          : 'The plot for the mayor’s house';
    }
    return town.badgeAt(p)?.name;
  }

  void _recordVisit() {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    if (!visits.contains(today)) visits.add(today);
  }

  Future<void> _only(Future<void> Function() f) async {
    if (_busy) return;
    _busy = true;
    ui.hideHelper();
    try {
      await f();
    } finally {
      _busy = false;
    }
  }

  void tabBuild() => _only(_buildMenu);
  void tabGoals() => _only(goals);
  void tabDays() => _only(townDays);
  void tabBoard() => _only(neighbours);
  void tabHome() {
    if (_busy || ui.building) return;
    ui.hideHelper();
    save();
    onLeaveTown();
  }

  /// Back to the app's Home from the town at any point outside a build
  /// (the town is kept as it is).
  void leave() {
    if (ui.building) return;
    save();
    onLeaveTown();
  }

  /// The three goals for the town (the demo's My goals), in words only.
  List<({String icon, String title, String line})> get goalList {
    final homes = _builds.where((b) => b.id.startsWith('B02')).length;
    final next = [
      for (final e in regionNames.entries)
        if (!state.explored.contains(e.key)) e.value,
    ];
    return [
      (
        icon: '🏡',
        title: 'Give every new family a home',
        line: switch (homes) {
          0 => 'The first family is on its way.',
          1 => 'One family moved in. More are coming!',
          _ => 'Families moved in. More are coming!',
        },
      ),
      (
        icon: '👋',
        title: 'Make friends with everyone in town',
        line: 'Tap someone in town to say hello.',
      ),
      next.isEmpty
          ? (
              icon: '🌷',
              title: 'Make your town the prettiest in the valley',
              line: 'Build gardens and parks.',
            )
          : (
              icon: '🧭',
              title: 'Explore ${next.first}',
              line: 'Keep building, and new land opens up.',
            ),
    ];
  }

  Future<void> goals() async {
    final list = goalList;
    final done = Completer<bool>();
    ui.openSheet(
      (_) => GoalsSheet(
        goals: list,
        onCard: () {
          if (!done.isCompleted) done.complete(true);
        },
        onOk: () {
          if (!done.isCompleted) done.complete(false);
        },
      ),
    );
    ui.say(
      'My goals. ${[for (final g in list) '${g.title}. ${g.line}'].join(' ')}',
    );
    final card = await done.future;
    await ui.closeSheet();
    if (card) await mayorCard();
  }

  /// One plant for each kind of question the child has met: a sprout,
  /// in flower a band up from their age's, golden two up.
  List<Plant> get plants {
    const names = {
      'add': 'Adding',
      'take': 'Taking away',
      'two-step': 'Two steps',
      'compare': 'Comparing',
    };
    final from = bandOrder.indexOf(band);
    return [
      for (final s in skills.toJson())
        if (names[s['id']] case final kind?)
          (
            kind: kind,
            stage: switch (bandOrder.indexOf('${s['band']}') - from) {
              <= 0 => 'sprout',
              1 => 'flower',
              _ => 'golden',
            },
          ),
    ];
  }

  /// Only the trophies earned: one not yet found is never shown as lost.
  List<Trophy> get trophies => [
    if (state.built.contains('B01')) (icon: '🧱', name: 'First Brick'),
    if (state.built.length >= 3) (icon: '🔨', name: 'Busy Builder'),
    if (state.explored.length > 1) (icon: '🧭', name: 'Land Explorer'),
    if (ui.spec.lanterns && visits.length >= 3)
      (icon: '🏮', name: 'Three Lanterns'),
    // doc 4: one right "Tricky one" (the demo gave it for buying land)
    if (ui.spec.trickyOne
        ? deeds.contains('tricky')
        : deeds.contains('land') && buyLand)
      (icon: '🏆', name: 'Tricky Champ'),
  ];

  /// What finds the next trophy, in words, in the trophies' order
  /// (null: all won). Never a count of what is left.
  String? get nextTrophy {
    final won = {for (final t in trophies) t.name};
    if (!won.contains('First Brick')) return 'build the mayor’s house';
    if (!won.contains('Busy Builder')) return 'finish 3 buildings';
    if (!won.contains('Land Explorer')) return 'explore new land';
    if (!won.contains('Tricky Champ')) {
      return ui.spec.trickyOne
          ? 'get a Tricky one right'
          : buyLand
          ? 'buy new land'
          : null;
    }
    return null;
  }

  /// The Scrapbook's stickers: a townsperson helped, once each.
  List<({String pic, String who})> get stickers {
    final seen = <String>{};
    return [
      for (final j in townJobs)
        if (deeds.contains('job-${j.id}') && seen.add(j.who))
          (pic: j.whoPic, who: j.who),
    ];
  }

  /// The Monday that starts the week of [d].
  static DateTime _weekOf(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  /// This week's lanterns lit: a day in town each, up to four.
  int get lanterns {
    final from = _weekOf(_now());
    final days = {
      for (final v in visits)
        if (!v.isBefore(from)) DateTime(v.year, v.month, v.day),
    };
    return math.min(4, days.length);
  }

  /// The level the child was last shown, kept with the deeds as
  /// "seen-L{n}" (the server's town has no field for it); null for a town
  /// from before this.
  int? get _levelSeen {
    for (final d in deeds) {
      if (d.startsWith('seen-L')) return int.tryParse(d.substring(6));
    }
    return null;
  }

  void _seeLevel(int n) {
    deeds
      ..removeWhere((d) => d.startsWith('seen-L'))
      ..add('seen-L$n');
  }

  /// The morning a new level shows (J6 §6.4): "Level N! Good morning,
  /// [title]!" with one true "because you…" line, read aloud, with a
  /// cheer that ends by itself. Once for each level; a town from before
  /// this starts from where it is, with no card.
  @visibleForTesting
  Future<void> runLevelMorning() => _levelMorning();

  Future<void> _levelMorning() async {
    final level = mayorLevel(roadDeeds);
    final seen = _levelSeen;
    if (seen != null && level <= seen) return;
    _seeLevel(level);
    save();
    if (seen == null) return;
    final done = [
      for (final d in levelDeeds)
        if (roadDeeds.contains(d.id)) d.did.replaceAll('{town}', townName),
    ];
    final why = done.skip(math.max(0, done.length - 2)).join(' and ');
    final line =
        'Level $level! Good morning, ${mayorTitle(roadDeeds)}! '
        'Because you $why.';
    _cheer();
    ui
      ..confetti += 1
      ..change();
    ui.say(line);
    await ui.ask(line, const [HelperBtn('Hooray!', BtnKind.yellow)]);
    ui.hideHelper();
  }

  /// Four lanterns lit this week: a lantern festival, once a week (a
  /// cheer, no coins). Behind the lanterns switch, off until redesigned.
  @visibleForTesting
  Future<void> runFestival() => _festival();

  Future<void> _festival() async {
    if (!ui.spec.lanterns || lanterns < 4) return;
    final week = 'fest-${_ymd(_weekOf(_now()))}';
    if (deeds.contains(week)) return;
    deeds
      ..removeWhere((d) => d.startsWith('fest-'))
      ..add(week);
    // no coins: coins are never given for days played (D-2026-12-24-11)
    _cheer();
    ui
      ..confetti += 1
      ..change();
    save();
    final line =
        'All four lanterns are lit! It’s a lantern festival in $townName!';
    ui.say(line);
    await ui.ask(line, const [HelperBtn('Hooray!', BtnKind.yellow)]);
    ui.hideHelper();
  }

  Future<void> mayorCard() async {
    final done = Completer<bool>(); // true: pick another look
    ui.openSheet(
      (_) => ListenableBuilder(
        listenable: ui,
        builder: (_, _) => MayorCardSheet(
          town: townName,
          deeds: roadDeeds,
          plants: plants,
          trophies: trophies,
          nextTrophy: nextTrophy,
          coins: ui.seeds,
          stickers: ui.spec.scrapbook ? stickers : null,
          lanterns: ui.spec.lanterns ? lanterns : null,
          face: mayorFace,
          voiceOn: ui.readAloud,
          onVoice: (on) {
            ui.readAloud = on;
            if (on) {
              ui.say('I’ll read to you!');
            } else {
              ui.hush();
            }
            ui.notifyListeners();
          },
          onPickLook: pickLook == null
              ? null
              : () {
                  if (!done.isCompleted) done.complete(true);
                },
          onOk: () {
            if (!done.isCompleted) done.complete(false);
          },
        ),
      ),
      tall: true,
    );
    ui.say(
      'Level ${mayorLevel(roadDeeds)}. ${mayorTitle(roadDeeds)}, Mayor of $townName.',
    );
    final another = await done.future;
    await ui.closeSheet();
    if (another) await pickLook?.call();
  }

  Future<void> _startJob(TownJob job) async {
    if (job.build) {
      await _buildMenu();
    } else if (job.id == 'land') {
      final land = forSale.firstOrNull;
      final r = regions.where((r) => r.land == land).firstOrNull;
      if (r != null) await _buyLand(r);
    } else {
      await _jobRound(job);
    }
  }

  /// Buying [r]'s land: enough coins, then Benny's three tricky questions.
  Future<void> _buyLand(Region r) async {
    final land = r.land!;
    if (session.seeds < landPrice) {
      final line =
          '${r.name} is for sale! You need more coins. Finish jobs to earn '
          'them!';
      ui.say(line);
      await ui.ask(line, const [HelperBtn('OK', BtnKind.yellow)]);
      ui.hideHelper();
      return;
    }
    final line =
        '${r.name} is for sale! Benny has 3 tricky questions. Answer them '
        'to buy it!';
    ui.say(line);
    final go = await ui.ask(line, const [
      HelperBtn('Not now', BtnKind.white),
      HelperBtn('Buy it!', BtnKind.yellow),
    ]);
    ui.hideHelper();
    if (go != 1) return;
    final job = townJobs.firstWhere((j) => j.id == 'land');
    final done = Completer<JobRoundResult>();
    final qs = lastRound = _roundFor(job);
    ui.openSheet(
      (_) => JobRoundSheet(
        job: job,
        questions: qs,
        // the asker's own voice (Ollie, Nana Rosa), else Bramble's
        say: (t) => ui.say(t, voice: townVoiceOf(job.who)),
        onDone: (res) {
          if (!done.isCompleted) done.complete(res);
        },
      ),
      tall: true,
    );
    final res = await done.future;
    await ui.closeSheet();
    if (res.left) {
      _tell('${r.name} will still be for sale later.');
      return;
    }
    session.seeds -= landPrice;
    // the number counts down to what is left, never jumps
    final from = ui.seeds;
    unawaited(
      game.tweens.run(700, (t) {
        ui
          ..seeds = (from - (from - session.seeds) * t).round()
          ..change();
      }),
    );
    state.explored.add(land);
    _jobsDone.add('land');
    _deed('land');
    save();
    await town.lookAt(r.ai, r.aj, 1, 1, toScale: 1.4, fy: 0.45, ms: 900);
    town.openSigns(state.explored);
    _cheer();
    ui
      ..confetti += 1
      ..change();
    final yours =
        '${r.name} is yours, Mayor! New buildings can go here now. '
        '${_canBuild(land)}';
    ui.say(yours);
    await ui.ask(yours, const [HelperBtn('Hooray!', BtnKind.yellow)]);
    ui.hideHelper();
  }

  /// A job round: three questions with the townsperson. Done, it is ticked
  /// off, with coins and confetti; left early, the job waits.
  /// The questions of the round now or last (for tests).
  @visibleForTesting
  List<JobQuestion>? lastRound;

  /// QST-07/31: with `job_pictures`, the demo's items for [job] (drawn
  /// pictures, answer cards); a job the demo doesn't write keeps its own.
  List<JobQuestion> _roundFor(TownJob job) {
    List<JobQuestion> draw({bool pictures = true}) => job.id == puzzleJob.id
        ? puzzleRound(band, _random)
        : (pictures && ui.spec.jobPictures
                  ? demoJobRound(job.id, band, _random)
                  : null) ??
              jobRound(job, band, _random);
    if (!skills.upToTen) return draw();
    // Kindergarten, up to 10 first: a round with no number above 10. The
    // demo's 1st grade rounds for some jobs always have one (teen
    // numbers), so the job's own questions are tried after them.
    // ponytail: drawn until one fits; a 1st grade generator capped at 10
    // if a job never fits.
    var round = draw();
    for (var n = 0; n < 200 && !round.every(_upToTen); n++) {
      round = draw(pictures: n < 50);
    }
    return round;
  }

  static bool _upToTen(JobQuestion q) =>
      q.answer <= 10 &&
      (q.choices ?? const []).every((c) => c <= 10) &&
      RegExp(r'\d+').allMatches(q.text).every((m) => int.parse(m[0]!) <= 10) &&
      (q.unchained == null || _upToTen(q.unchained!));

  Future<void> _jobRound(TownJob job) async {
    final qs = lastRound = _roundFor(job);
    final done = Completer<JobRoundResult>();
    ui.openSheet(
      (_) => JobRoundSheet(
        job: job,
        questions: qs,
        // the asker's own voice (Ollie, Nana Rosa), else Bramble's
        say: (t) => ui.say(t, voice: townVoiceOf(job.who)),
        onDone: (r) {
          if (!done.isCompleted) done.complete(r);
        },
      ),
      tall: true,
    );
    final r = await done.future;
    await ui.closeSheet();
    if (r.left) {
      _tell('${job.who} will wait for you.');
      return;
    }
    _jobsDone.add(job.id);
    if (job.id == 'post') _deed('post');
    // a sticker in the Scrapbook for the townsperson helped
    _deed('job-${job.id}');
    session.seeds += jobCoins;
    ui
      ..confetti += 1
      ..change();
    save();
    await _countSeeds(jobCoins);
  }

  // ── drawing a road (the demo's 🛤️, free) ──

  /// The strokes drawn since Draw a road, for Undo; null when not drawing.
  List<List<(int, int)>>? _road;

  /// Draw a road: a finger across the town lays it, a tile at a time.
  Future<void> drawRoad() async {
    _road = [];
    final done = Completer<void>();
    town.dragEnabled = false;
    void tip(String t) {
      ui
        ..placeBar = true
        ..placeButtons = true
        // Done is grey while a road joins nothing (a tap still says why)
        ..placeFits = !_looseRoad()
        ..placeTip = t
        ..placeBackLabel = 'Undo'
        ..placeHereLabel = '✓ Done'
        ..onPlaceBack = _undoRoad
        ..onPlaceHere = () {
          // a road goes somewhere: one that joins nothing is not done
          if (_looseRoad()) {
            _roadTip?.call(_joinLine);
            ui.say(_joinLine);
            AuraHaptics.tap();
            return;
          }
          if (!done.isCompleted) done.complete();
        }
        ..change();
    }

    _roadTip = tip;
    const line = 'Drag your finger across the town to draw a road.';
    tip(line);
    ui.say(line);
    await done.future;
    _road = null;
    _roadTip = null;
    _fingers = 0;
    _pinching = false;
    town.dragEnabled = true;
    ui
      ..placeBar = false
      ..placeBackLabel = 'Put back'
      ..placeHereLabel = 'Place here'
      ..onPlaceBack = null
      ..onPlaceHere = null
      ..change();
    save();
  }

  void Function(String)? _roadTip;
  String? _roadSaid;

  static const _joinLine =
      'Roads must join a path or another road. Draw it to one, or tap Undo.';

  /// Fingers on the map, and whether two went down: a pinch zooms the map
  /// and lays no road (Vishal, 31 Dec: the finger that started a zoom
  /// left a road tile behind).
  int _fingers = 0;
  bool _pinching = false;

  /// A road drawn since Draw a road that joins no path and no other road,
  /// at either end or anywhere along it.
  bool _looseRoad() {
    final strokes = _road;
    if (strokes == null) return false;
    final fresh = {for (final s in strokes) ...s};
    return fresh.isNotEmpty && !town.roadsJoined(fresh);
  }

  /// Says how the roads drawn so far stand, and greys Done while one
  /// joins nothing.
  void _roadState() => _roadTip?.call(
    _looseRoad() ? _joinLine : 'Nice road! Draw more, or tap Done.',
  );

  /// The stroke the first finger of a pinch began is taken back.
  void _dropStroke() {
    final strokes = _road;
    if (strokes == null || strokes.isEmpty) return;
    town.roads.removeAll(strokes.removeLast());
  }

  /// Ends a road being drawn (for tests).
  @visibleForTesting
  void finishRoad() => ui.onPlaceHere?.call();

  /// A finger on the map while drawing a road, at screen point [p].
  @visibleForTesting
  void roadAt(Offset p, {bool start = false}) => _roadAt(p, start: start);

  void _roadAt(Offset p, {bool start = false}) {
    final strokes = _road;
    if (strokes == null) return;
    if (start || strokes.isEmpty) strokes.add([]);
    final n = town.tileAt(p);
    final tile = (n.i, n.j);
    if (town.roads.contains(tile)) return;
    final problem = town.roadProblem(n.i, n.j);
    if (problem != null) {
      if (_roadSaid != problem) {
        _roadSaid = problem;
        _roadTip?.call(problem);
        ui.say(problem);
      }
      return;
    }
    // a quick finger skips tiles: the road fills in between, so it is
    // never a row of stepping stones
    final last = strokes.last.isEmpty ? null : strokes.last.last;
    if (last != null) {
      var (a, b) = last;
      while ((a - tile.$1).abs() + (b - tile.$2).abs() > 1) {
        if (a != tile.$1) {
          a += tile.$1 > a ? 1 : -1;
        } else {
          b += tile.$2 > b ? 1 : -1;
        }
        final step = (a, b);
        if (town.roads.contains(step) || town.roadProblem(a, b) != null) {
          continue;
        }
        town.roads.add(step);
        strokes.last.add(step);
      }
    }
    town.roads.add(tile);
    strokes.last.add(tile);
    AuraHaptics.tap();
  }

  void _roadUp() {
    final strokes = _road;
    if (strokes == null || strokes.isEmpty || strokes.last.isEmpty) return;
    _roadSaid = null;
    final loose = _looseRoad();
    _roadState();
    ui.say(loose ? _joinLine : 'Nice road!');
  }

  void _undoRoad() {
    final strokes = _road;
    if (strokes == null) return;
    while (strokes.isNotEmpty && strokes.last.isEmpty) {
      strokes.removeLast();
    }
    if (strokes.isEmpty) return;
    town.roads.removeAll(strokes.removeLast());
    if (strokes.every((s) => s.isEmpty)) {
      _roadTip?.call('Drag your finger across the town to draw a road.');
    } else {
      _roadState();
    }
  }

  // ── making a build bigger (the demo's ⬆ Make it bigger) ──

  /// A finished build's card: its size, About, and Make it bigger.
  /// A tap on the mayor's house: what it is, and About.
  Future<void> _mayorHouseCard() async {
    final t = content.item('B01');
    const line = 'Your house, Mayor! This is where you look after the town.';
    ui.say(line);
    final a = await ui.ask(line, const [
      HelperBtn('About', BtnKind.white),
      HelperBtn('OK', BtnKind.yellow),
    ]);
    ui.hideHelper();
    if (a == 0) await _learn(t);
  }

  Future<void> _buildCard(Placed e, CatalogItem t) async {
    final name = t.name.toLowerCase();
    if (e.size >= 3) {
      // in words: a size rating would be a level (no levels for the child)
      final line = 'The $name is as big as it gets!';
      ui.say(line);
      final a = await ui.ask(line, const [
        HelperBtn('About', BtnKind.white),
        HelperBtn('OK', BtnKind.yellow),
      ]);
      ui.hideHelper();
      if (a == 0) await _learn(t);
      return;
    }
    final line = 'The $name. Want to make it bigger?';
    ui.say(line);
    final a = await ui.ask(line, const [
      HelperBtn('About', BtnKind.white),
      HelperBtn('⬆ Make it bigger', BtnKind.yellow),
    ]);
    ui.hideHelper();
    if (a == 0) {
      await _learn(t);
      return;
    }
    await makeBigger(e, t);
  }

  /// Two of Benny's building questions, then the build grows a size.
  Future<void> makeBigger(Placed e, CatalogItem t) async {
    const job = TownJob(
      id: 'bigger',
      icon: '⬆',
      title: 'Make it bigger',
      place: 'With Benny the builder',
      fromDay: 1,
      who: 'Benny',
      whoPic: '🧔',
      questions: 2,
      pays: false,
    );
    final qs = lastRound = _roundFor(job);
    final done = Completer<JobRoundResult>();
    ui.openSheet(
      (_) => JobRoundSheet(
        job: job,
        questions: qs,
        // the asker's own voice (Ollie, Nana Rosa), else Bramble's
        say: (t) => ui.say(t, voice: townVoiceOf(job.who)),
        onDone: (r) {
          if (!done.isCompleted) done.complete(r);
        },
      ),
      tall: true,
    );
    final r = await done.future;
    await ui.closeSheet();
    if (r.left) {
      _tell('The building will wait. Tap it any time.');
      return;
    }
    e
      ..size = math.min(3, e.size + 1)
      ..grow = 0;
    save();
    await town.lookAt(e.i, e.j, e.w, e.h, toScale: 1.5, fy: 0.55, ms: 700);
    await game.tweens.run(900, (k) => e.grow = Curves.easeOutBack.transform(k));
    e.grow = 1;
    _cheer();
    ui
      ..confetti += 1
      ..change();
    final line = e.size >= 3
        ? 'Now the ${t.name.toLowerCase()} is as big as it gets!'
        : 'The ${t.name.toLowerCase()} got bigger!';
    ui.say(line);
    await ui.ask(line, const [HelperBtn('Hooray!', BtnKind.yellow)]);
    ui.hideHelper();
  }

  /// What the coins are for, when the child taps the coins plate.
  void tapCoins() {
    if (_busy || ui.building || _foxAsking) return;
    _tell(
      'These are your coins! You earn them when you finish a build or a '
      'job. Save them to buy new land.',
    );
  }

  /// The fox says [line] on a card with no buttons, read aloud, and the
  /// card goes by itself once there has been time to read it (or sooner,
  /// with its close key). A card nobody can close would stay for ever.
  void _tell(String line) {
    unawaited(ui.ask(line));
    ui.say(line);
    final ms = (2600 + line.length * 55).clamp(2600, 7000);
    unawaited(
      heard(ms).then((_) {
        if (ui.helper?.text == line) ui.hideHelper();
      }),
    );
  }

  Future<void> townDays([int lanterns = 4]) async {
    if (!ui.spec.lanterns) lanterns = 0;
    final now = _now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final lit = visits.where((v) => !v.isBefore(monday)).length;
    final n = visits.isEmpty ? 1 : visits.length;
    final done = Completer<void>();
    ui.openSheet(
      (_) => TownDaysSheet(
        town: townName,
        days: n,
        lit: lit,
        total: lanterns,
        onOk: () => done.complete(),
      ),
    );
    ui.say(
      lanterns == 0
          ? '$n ${n == 1 ? 'day' : 'days'} in $townName.'
          : '$n ${n == 1 ? 'day' : 'days'} in $townName. $lit of $lanterns lanterns are lit this week.',
    );
    await done.future;
    await ui.closeSheet();
  }

  /// The child's stars this week: builds finished since Monday, and
  /// every land explored beyond the first.
  int get starsThisWeek {
    final now = _now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - 1),
    ).millisecondsSinceEpoch;
    return _builds.where((b) => b.at >= monday).length +
        math.max(0, state.explored.length - 1);
  }

  /// Neighbour towns: the valley this week. The towns and their stars come
  /// from the server and grow through the week; with none ever read (no
  /// internet yet) only the child's own town shows.
  Future<void> neighbours() async {
    state.problemsTried = session.log.length;
    final stars = starsThisWeek;
    Valley? v;
    try {
      v = await valley?.call();
    } on Object catch (e) {
      debugPrint('valley not read: $e');
    }
    final all = [
      for (final t in v?.towns ?? const <({String name, int stars})>[])
        (name: t.name, stars: t.stars, me: false),
      (name: townName, stars: stars, me: true),
    ];
    // stable, highest first; our town wins a tie
    for (var i = 1; i < all.length; i++) {
      var j = i;
      while (j > 0 &&
          (all[j].stars > all[j - 1].stars ||
              (all[j].stars == all[j - 1].stars && all[j].me))) {
        final t = all[j];
        all[j] = all[j - 1];
        all[j - 1] = t;
        j--;
      }
    }
    final me = all.indexWhere((e) => e.me);
    final rows = all.sublist(math.max(0, me - 2), math.min(all.length, me + 3));
    final done = Completer<void>();
    ui.openSheet(
      (_) => NeighboursSheet(
        rows: rows,
        stars: stars,
        offline: v == null,
        onOk: () => done.complete(),
      ),
    );
    ui.say('$townName has $stars ${stars == 1 ? 'star' : 'stars'} this week.');
    await done.future;
    await ui.closeSheet();
  }

  // ── day one: the mayor arrives ──

  Future<void> _waitPlotTap() {
    final c = Completer<void>();
    _onPlotTap = () => c.complete();
    return c.future;
  }

  Future<void> _arrive() async {
    await wait(400);
    // Grandpa Bramble's welcome (the v5 demo's STORY-02 to 04)
    await ui.ask(
      'Hello there! I’m Grandpa Bramble. Welcome to Maple Valley.',
      const [HelperBtn('Hello!', BtnKind.yellow)],
    );
    await ui.ask(
      'This valley has fields and a river, and people who need help, but '
      'no mayor. They asked me to find someone kind and clever. I found you!',
      const [HelperBtn('Me?!', BtnKind.yellow)],
    );
    await ui.ask(
      'A mayor builds the town and helps its people. Every building needs '
      'good math, and I’ll help you.',
      const [HelperBtn('Let’s do it', BtnKind.yellow)],
    );
    ui.hideHelper();
    if (pickLook case final pick?) {
      ui.say('Every mayor looks different. Which one is you?');
      await pick();
    }
    await nameTown();
    await ui.ask(
      'Mayor of $townName! Every mayor needs a home. Let’s build yours.',
      const [HelperBtn('Show me', BtnKind.yellow)],
    );
    ui.hideHelper();
    _introSeen = true;
    save();
    await _toThePlot();
  }

  /// The child names the town: a sign, or their own.
  Future<void> nameTown() async {
    const line = 'Every town needs a name. Pick one, or make up your own!';
    final done = Completer<void>();
    ui.openSheet(
      (_) => NameTownSheet(
        names: [...townNames, if (band == 'D') ...olderTownNames],
        random: _random,
        say: ui.say,
        onDone: (id, name) {
          _townId = id;
          _ownName = id == ownTownId ? name : null;
          ui
            ..townName = townName
            ..change();
          if (!done.isCompleted) done.complete();
        },
      ),
    );
    ui.say(line);
    await done.future;
    await ui.closeSheet();
    _cheer();
    save();
  }

  /// The plot glows and waits for a tap: for a new mayor after the hello,
  /// and for one who came back before choosing.
  Future<void> _toThePlot() async {
    town.glowOn = true;
    town.setBubble('The mayor needs a house!');
    _signsTalk = true;
    ui
      ..dragTip = true
      ..change();
    void hideTip() {
      if (!ui.dragTip) return;
      ui
        ..dragTip = false
        ..change();
    }

    town.onDragStart = () {
      town.onDragStart = null;
      hideTip();
    };
    unawaited(wait(6000).then((_) => hideTip()));
    await _waitPlotTap();
    town.setBubble(null);
    _signsTalk = false;
    await _chooseHouse();
  }

  /// A house part-built on an earlier visit stands on its plot, waiting.
  Future<void> _resumeHouse() async {
    _houseDrawn = true;
    await game.kitReady;
    town.drawHouse(_savedHouse, site: true);
    town.setBubble('The house is waiting!');
    _signsTalk = true;
    await _waitPlotTap();
    town.setBubble(null);
    _signsTalk = false;
    final stop = town.construction(mayorPlot.i, mayorPlot.j, 2, 2);
    await ui.ask('Ready to keep building your house?', const [
      HelperBtn('Let’s build', BtnKind.yellow),
    ]);
    ui.hideHelper();
    stop();
    await _houseLoop();
  }

  Future<void> _chooseHouse() async {
    for (;;) {
      final pick = Completer<bool>();
      ui.openSheet(
        (_) => ChooseSheet(
          name: content.buildName('B01'),
          pieces: content.buildPieces('B01'),
          onPick: () => pick.complete(true),
          onClose: () => pick.complete(false),
        ),
      );
      final yes = await pick.future;
      await ui.closeSheet();
      if (yes) break;
      town.setBubble('The mayor needs a house!');
      _signsTalk = true;
      await _waitPlotTap();
      town.setBubble(null);
      _signsTalk = false;
    }
    town.glowOn = false;
    _houseDrawn = true;
    await game.kitReady;
    // the building site drops onto the plot
    await game.tweens.run(450, (e) {
      town
        ..ghostDy = -40 * (1 - e)
        ..ghostAlpha = e
        ..drawHouse(null, site: true);
    });
    for (;;) {
      final stop = town.construction(mayorPlot.i, mayorPlot.j, 2, 2);
      final t = await ui.ask('Ready, Mayor? Let’s build it together!', const [
        HelperBtn('Not yet', BtnKind.white),
        HelperBtn('Let’s build', BtnKind.yellow),
      ]);
      ui.hideHelper();
      stop();
      if (t == 1) break;
      town.setBubble('The house is waiting!');
      _signsTalk = true;
      await _waitPlotTap();
      town.setBubble(null);
      _signsTalk = false;
    }
    await _houseLoop();
  }

  // ── the harder question (docs 3, 4, 6 and 9: the "Tricky one") ──

  /// The finished building the "Tricky one" bubble stands over, by id
  /// (doc 10's day.trickyOn); null: no bubble. It goes when the question
  /// is answered or refused, and at goodnight.
  String? _trickyOn;

  /// Today's bubbles shown, answered or not; a new day starts at 0.
  int _trickyOffers = 0;
  static const trickyADay = 3;
  static const _trickyPin = 'tricky';

  /// The last building finished had no miss in any piece.
  bool _cleanBuild = false;

  Placed? get _trickyPlaced => _trickyOn == null || !ui.spec.trickyOne
      ? null
      : town.placed.where((p) => p.id == _trickyOn && p.done).firstOrNull;

  /// The "Tricky one" on [e], or null when there is none (point 9): its
  /// last piece one band up, or a harder question of it in the band it
  /// plays at (the grade's); never above the school grade.
  ({String band, bool harder})? _trickyFor(Placed e) {
    final playing = skills.next(content.piecesOf(e.id).last).band;
    final b = trickyBand(playing, grade ?? band, kindergarten: kindergarten);
    return b == null ? null : (band: b, harder: b == playing);
  }

  /// After [e] is finished (not an upgrade, not a crop picked): with no
  /// miss in it, fewer than 3 today and a band to go up to, the bubble
  /// waits over it. Showing it uses one of the day's 3.
  void _offerTricky(Placed e) {
    if (!ui.spec.trickyOne ||
        !_cleanBuild ||
        _trickyOffers >= trickyADay ||
        _trickyFor(e) == null) {
      return;
    }
    _trickyOn = e.id;
    _trickyOffers++;
    save();
  }

  /// A tap on the bubble: "Want a tricky one?". "Not now" takes the
  /// bubble away; ‹ on the question leaves it there.
  Future<void> _trickyAsk() async {
    final e = _trickyPlaced;
    if (e == null) return;
    const ask = 'You got them all! Want a tricky one?';
    ui.say(ask);
    final yes = await ui.ask(ask, const [
      HelperBtn('Not now', BtnKind.white),
      HelperBtn('Yes, tricky!', BtnKind.yellow),
    ]);
    ui.hideHelper();
    if (yes != 1) {
      _trickyOn = null;
      save();
      return;
    }
    // (if the band moved up since the bubble showed, the grade is the
    // limit)
    final def = content.piecesOf(e.id).last;
    final t = _trickyFor(e);
    final u = makeProblem(
      def,
      t?.band ?? grade ?? band,
      harder: t?.harder ?? true,
      avoid: _lastSlots[def.id],
      rnd: _random,
    );
    final d = modelFor(u);
    lastServed = u;
    ui
      ..building = true
      ..buildLite = true
      ..change();
    town.calmAround(e, true);
    final stage = BuildStage.of(town.screen, safeTop, 0);
    ui.stage = stage;
    await _frame(
      e,
      stage.centre.dx / town.screen.width,
      stage.centre.dy / town.screen.height,
      stage.radius * BuildStage.artFill,
    );
    ui
      ..say('Here comes a tricky one!')
      ..step(content.item(e.id).name, 0, 1);
    _armLeave();
    // ‹ goes straight back to the town, with no "Take a break?"
    ui.onBack = () {
      final l = _leave;
      if (l != null && !l.isCompleted) l.complete();
    };
    var right = false;
    try {
      // one try, no Help
      final v = await _g(_solve(u, model: d, go: 'Check'));
      _trickyOn = null;
      right = v == u.answer;
      ui.closePanel();
      if (!right) {
        // nothing is lost, and the answer is never shown or said
        await _g(
          ui.teachSteps(
            'That one was tricky! Let’s look at it together.',
            trickySteps(d.steps, u.answer),
            'OK',
            (_) {},
            small: town.screen.height < 700,
          ),
        );
      }
    } on LeftBuild {
      // the bubble stays until goodnight
    } finally {
      _disarmLeave();
      ui
        ..onBack = null
        ..closePanel()
        ..hideChrome()
        ..building = false
        ..buildLite = false
        ..change();
      town
        ..calmAround(e, false)
        ..badgesVisible = true;
    }
    await town.lookAt(e.i, e.j, e.w, e.h, toScale: 1.4, fy: 0.5);
    if (right) _deed('tricky');
    save();
    if (!right) return;
    // a line, not a card
    const won = 'Wow, you did the tricky one!';
    ui.say(won);
    unawaited(ui.ask(won));
    unawaited(
      wait(2600).then((_) {
        if (ui.helper?.text == won) ui.hideHelper();
      }),
    );
  }

  // ── leaving a build part-way ("Take a break?") ──

  Completer<void>? _leave;
  bool _asking = false;

  void _armLeave() => _leave = Completer<void>();
  void _disarmLeave() => _leave = null;

  /// Awaits [f], unless the child leaves first (the demo's `G`).
  Future<T> _g<T>(Future<T> f) {
    final l = _leave;
    if (l == null) return f;
    return Future.any([f, l.future.then<T>((_) => throw LeftBuild())]);
  }

  Future<void> _takeBreak(String name) async {
    if (_asking || _leave == null) return;
    _asking = true;
    final pick = Completer<bool>();
    ui.openSheet(
      (_) => BreakSheet(
        name: name,
        onKeep: () => pick.complete(false),
        onLeave: () => pick.complete(true),
      ),
    );
    ui.say('Take a break?');
    final go = await pick.future;
    await ui.closeSheet();
    _asking = false;
    final l = _leave;
    if (go && l != null && !l.isCompleted) l.complete();
  }

  // ── the mayor's house ──

  int _plays = 0; // vm
  bool _askedWhy = false; // ym
  List<Problem>? _house; // bm
  int _houseAt = 0; // xm
  int? _checkAt; // Sm
  final _wholeOrPart = <bool>[]; // Em
  final _strategies = <String>[]; // Om
  int _nudge = 0; // Am

  Future<void> _houseLoop() async {
    for (;;) {
      _armLeave();
      ui.onBack = () => _takeBreak(content.buildName('B01'));
      try {
        await _buildHouse();
        _disarmLeave();
        ui.onBack = null;
        return;
      } on LeftBuild {
        _disarmLeave();
        ui
          ..onBack = null
          ..closePanel()
          ..hideChrome()
          ..hideHelper()
          ..siteCheckOn = false
          ..siteCheck = null
          ..pickHook = null;
        site
          ..markGap(null, false)
          ..dimmed = false;
        await game.tweens.run(350, (e) => site.alpha = 1 - e);
        town.drawHouse(site.built.asDone(false), site: true);
        site.visible = false;
        town
          ..visible = true
          ..alpha = 1;
        ui
          ..building = false
          ..change();
        await town.zoom(false);
        town.setBubble('The house is waiting!');
        _signsTalk = true;
        await _waitPlotTap();
        town.setBubble(null);
        _signsTalk = false;
        final stop = town.construction(mayorPlot.i, mayorPlot.j, 2, 2);
        await ui.ask('Ready to keep building your house?', const [
          HelperBtn('Let’s build', BtnKind.yellow),
        ]);
        ui.hideHelper();
        stop();
      }
    }
  }

  Future<void> _buildHouse() async {
    var askedNow = false;
    final name = content.buildName('B01');
    final count = content.buildPieces('B01');
    final defs = content.piecesOf('B01');
    const keys = ['walls', 'roof', 'chimneyTop'];
    final first = session.log.isEmpty;
    if (_house == null) {
      _plays++;
      final e = <Problem>[];
      for (final t in defs) {
        final prev = e.isEmpty ? null : e.last;
        e.add(
          // (the house is one drawing, so all three pieces are in the
          // age's own band and one unit)
          makeProblem(
            t,
            band,
            firstPlay: first,
            // the chimney starts where the roof ended: the roof as built
            // on an earlier visit, or this visit's roof problem
            prefer: t.id == 'B01-P3' && prev != null
                ? {
                    'a': _savedPieces >= 2 && _savedHouse?.roof != null
                        ? _savedHouse!.roof!.round()
                        : prev.answer,
                  }
                : null,
            rnd: _random,
          ),
        );
      }
      _house = e;
      _houseAt = 0;
      _checkAt = null;
      final kept = _savedHouse;
      double truth(int n, double? built) =>
          n < _savedPieces && built != null ? built : e[n].answer.toDouble();
      site.reset((
        walls: truth(0, kept?.walls),
        roof: truth(1, kept?.roof),
        chimneyTop: truth(2, kept?.chimneyTop),
      ));
      if (kept != null && _savedPieces > 0) {
        // the pieces built on an earlier visit are already standing
        site.built = kept;
        _houseAt = _savedPieces;
      }
      _savedHouse = null;
      _savedPieces = 0;
    }
    final a = _house!;
    await game.kitReady;
    layoutSite();
    await town.zoom(true);
    site
      ..visible = true
      ..alpha = 0;
    ui
      ..building = true
      ..change();
    await game.tweens.run(350, (e) {
      site.alpha = e;
      town.alpha = 1 - e;
    });
    town.visible = false;

    var rung = 0;
    for (var n = _houseAt; n < a.length; n++) {
      final c = a[n];
      final key = keys[n];
      final check = ui.spec.siteChecks && n > 0 && _checkAt == null
          ? content.checkBefore(c.def.id, band) ??
                (n == 1 ? content.checkToTry(tryCheck, band) : null)
          : null;
      if (check != null) {
        ui.stepCheck(name, n, count);
        site.dimmed = true;
        session.checks.add(await _g(_siteCheck(check, first)));
        site.dimmed = false;
        _checkAt = n;
      }
      ui.step(name, n, count, _checkAt);
      if (n == 0 && c.family == 'PW') await _wholeOrPartStep(c);
      final d = await _solveHousePiece(c, key, rung);
      // the piece stands: kept now, whatever the child does next
      _houseAt = n + 1;
      save();
      if (d.clean && !askedNow && !_askedWhy && _plays % 3 == 1) {
        askedNow = true;
        await _howDidYou(c);
      }
      rung = d.rung >= 3 ? 1 : 0;
      // QST-12: a sum that didn't fit: the next piece starts with the
      // drawing (the bond shown)
      if (n + 1 < a.length && _drawFirst.remove(a[n + 1].family)) {
        rung = math.max(rung, 2);
      }
      // no similar problem straight after help (D-2026-12-24-08): a
      // piece taught by the worked steps goes on to the next piece
    }
    _house = null;
    _askedWhy = askedNow;
    ui.closePanel();
    await _houseDone();
  }

  /// A question is done: what it says about how hard the next should be.
  void _learned(Problem e, PieceLog log) => skills.record(
    e.def,
    e.band,
    outcome: log.outcome ?? 'taught',
    hints: log.hintsAsked,
    day: _ymd(_now()),
  );

  Future<void> _wholeOrPartStep(Problem e) async {
    final parts = (e.parts[0].value, e.parts[1].value);
    ui
      ..step(content.buildName('B01'), 0, content.buildPieces('B01'))
      ..setPlate(HousePlate(e, null))
      ..showBond(parts, null, 'decide');
    layoutSite();
    final t = await _g(
      ui.decide(wholeOrPart(e), const ['The whole', 'A part']),
    );
    final right = t == 1;
    _judged(right);
    _wholeOrPart.add(right);
    final line = right
        ? 'Yes! The ${e.parts[1].label} is a part. The ${e.wholeLabel} sits on top.'
        : 'The whole sits on top. The ${e.parts[1].label} is a part of the ${e.wholeLabel}.';
    ui
      ..showBond(parts, null, 'hint')
      ..coachSay(line)
      ..clearControls()
      ..say(line);
    await heard(2600);
    ui
      ..hideBond()
      ..closePanel();
  }

  /// QST-12: families whose next problem starts with the drawing, after a
  /// sum that didn't fit.
  final _drawFirst = <String>{};

  /// QST-27: each piece's last numbers, so the next time it comes they
  /// change.
  final _lastSlots = <String, Map<String, int>>{};

  /// The build piece served last (for tests).
  @visibleForTesting
  Problem? lastServed;

  /// After a clean answer. "How did you get it?" is gone (Ashutosh,
  /// D-2026-12-24-02); "Which sum did you do?" is asked straight away, and
  /// only behind method_check.
  Future<void> _howDidYou(Problem p) async {
    if (!ui.spec.methodCheck) return;
    final sums = partWholeSums(p, _random);
    if (sums == null) return;
    await _whichSum(p, sums);
    ui.closePanel();
  }

  /// "Which sum did you do?" (QST-12), after "I just knew it": one tap.
  /// A sum that fits leaves the answer as right alone; one that doesn't
  /// counts it as an answer without the method, and the next problem of
  /// that kind starts with the drawing. Nothing is said to be wrong.
  Future<void> _whichSum(Problem p, List<SumCard> sums) async {
    final t = await _g(
      ui.decide('Which sum did you do?', [for (final c in sums) c.text]),
    );
    if (sums[t].fits) {
      const line = 'Yes, that sum fits!';
      ui
        ..coachSay(line)
        ..clearControls()
        ..say(line);
    } else {
      skills.withoutMethod(p.def);
      _drawFirst.add(p.family);
      final right = sums.firstWhere((c) => c.fits).text;
      final line = 'This sum fits the bars: $right';
      ui
        ..coachSay(line)
        ..clearControls()
        ..say(line);
    }
    await heard(2200);
  }

  /// The help after a wrong answer [v] to [u], as the design docs set it
  /// (doc 1, step 5; doc 3, "What each miss does"): the first miss offers
  /// "Fix it", back to the question with no line so the child tries first,
  /// or "Show me", back with hint 1; the second miss works this problem's
  /// own steps, and the piece ends taught. Help never says the answer.
  Future<({int ladder, bool taught, String coach, bool shown})> _helpAfterMiss(
    Problem u,
    ProblemModel d,
    int v,
    int ladder,
    bool taught, {
    bool small = false,
    String done = 'Build it',
  }) async {
    // QST-18: a renaming slip steps back to its side lesson, right away
    // when it is today's one new idea or a skill met before; then back to
    // the same piece. Once a problem: it counts as the first help, so the
    // next miss moves on, never the same lesson again
    final slip = diagnose(u, v);
    if (ui.spec.sideLessons &&
        slip != null &&
        renamingSlips.contains(slip.type) &&
        !identical(_sideLessonOn, u)) {
      final skill = slip.type == 'carry_dropped'
          ? addRenaming
          : takeAwayRenaming;
      if (_mayStepBack(skill)) {
        _sideLessonOn = u;
        await _sideLesson(skill);
        return (ladder: ladder + 1, taught: taught, coach: '', shown: false);
      }
      // a second new idea today: the side lesson first on the next day
      _sideFirst[skill] = _ymd(_now());
    }
    final step = ladder + 1;
    if (step == 1) {
      // QST-15: the mistake's own question, when it is on the family's
      // list; else the bars' plain one
      final pick = await ui.ask(
        slip?.help ?? (v < u.answer ? d.tooSmall : d.tooBig),
        const [
          HelperBtn('🔧 Fix it', BtnKind.yellow),
          HelperBtn('✋ Show me', BtnKind.small),
        ],
      );
      ui.hideHelper();
      return pick == 1
          ? (ladder: step, taught: taught, coach: d.hints.first, shown: true)
          : (ladder: step, taught: taught, coach: '', shown: false);
    }
    // the second miss: the worked steps walk this problem's own numbers,
    // and the child types each sum (doc 3; the last of the read-only
    // steps is the answer sentence)
    await ui.workSteps(
      'Let’s work it out together.',
      workedSteps(u, d.steps.last),
      done,
      small: small,
      grade: u.band,
    );
    return (ladder: step, taught: true, coach: '', shown: false);
  }

  /// QST-18: skills this child has stepped back to (met), the day of
  /// today's one new idea, and side lessons waiting for the next day.
  final _metSkills = <String>{};
  String? _newIdeaDay;
  final _sideFirst = <String, String>{};

  /// The problem a side lesson was given on (once a problem).
  Problem? _sideLessonOn;

  /// Whether a step back into [skill] may happen now: a skill met before
  /// may; a new one only as the day's one new idea (journey J5).
  bool _mayStepBack(String skill) {
    if (_metSkills.contains(skill)) return true;
    final today = _ymd(_now());
    if (_newIdeaDay == today) return false;
    _newIdeaDay = today;
    _metSkills.add(skill);
    return true;
  }

  /// A side lesson waiting from an earlier day, before the next piece.
  Future<void> _sideLessonsDue() async {
    final today = _ymd(_now());
    for (final e in [..._sideFirst.entries]) {
      if (e.value == today || !_mayStepBack(e.key)) continue;
      _sideFirst.remove(e.key);
      await _sideLesson(e.key);
    }
  }

  /// The side lesson for [skill] (6.6.4) on the kit's tap and count
  /// picture, with its own numbers: a step at a time, cards to answer. A
  /// miss: "Look at the blocks again"; a second: the step's number is
  /// shown and the lesson goes on.
  /// For tests: run [skill]'s side lesson, and the one shown last.
  @visibleForTesting
  Future<void> sideLessonForTest(String skill) => _sideLesson(skill);
  @visibleForTesting
  SideLesson? lastSideLesson;
  @visibleForTesting
  bool mayStepBackForTest(String skill) => _mayStepBack(skill);

  Future<void> _sideLesson(String skill) async {
    final lesson = sideLessonFor(skill, _random);
    lastSideLesson = lesson;
    final picture = ValueNotifier(lesson.steps.first.picture);
    _showCheck(
      (_) => ValueListenableBuilder<CountPicture>(
        valueListenable: picture,
        builder: (_, p, _) => CountBoard(picture: p),
      ),
    );
    try {
      await ui.ask('${lesson.title}. Let’s look at it with blocks.', const [
        HelperBtn('OK', BtnKind.yellow),
      ]);
      ui.hideHelper();
      for (final step in lesson.steps) {
        picture.value = step.picture;
        int? last;
        for (var misses = 0; ;) {
          final t = await ui.askTiles(
            step.prompt,
            const [],
            sideCards(step.answer, _random),
            last: last,
          );
          ui.closePanel();
          if (t == step.answer) break;
          last = t;
          misses++;
          if (misses >= 2) {
            await ui.ask(
              'It’s ${step.answer}. ${step.picture.described}.',
              const [HelperBtn('Next', BtnKind.yellow)],
            );
            ui.hideHelper();
            break;
          }
          await ui.ask('Look at the blocks again.', const [
            HelperBtn('🔧 Fix it', BtnKind.yellow),
          ]);
          ui.hideHelper();
        }
      }
      await ui.ask('Now back to your build!', const [
        HelperBtn('OK', BtnKind.yellow),
      ]);
      ui.hideHelper();
    } finally {
      ui
        ..closePanel()
        ..siteCheckOn = false
        ..change();
      await wait(300);
      ui
        ..siteCheck = null
        ..change();
      picture.dispose();
    }
  }

  /// QST-28: one practice action on [u]'s finished model, in bands C–D
  /// once its kind is secure, taking turns: "Which question fits this
  /// bar?" and "True or false?". A wrong tap gets the reflection question,
  /// never the answer. Practice: nothing is built, earned or counted.
  /// Whether one ran.
  /// QST-28: the comparison families met so far (for "What changed?",
  /// which waits until both forms are met).
  final _metCompare = <String>{};

  /// "What changed?" (6.8.1): after a comparison, its pair with one word
  /// changed and the same numbers. First a prediction tap (practice: no
  /// credit), then the pair is solved as usual (it counts).
  Future<bool> _whatChanged(Problem u) async {
    if (!ui.spec.newActions ||
        !(u.band == 'C' || u.band == 'D') ||
        !_metCompare.containsAll(const ['CMm', 'CMl'])) {
      return false;
    }
    final e = whatChangedOf(u);
    if (e == null) return false;
    final d = modelFor(e);
    final known = e.parts.first.label;
    await ui.ask('What changed? One word is different.', const [
      HelperBtn('OK', BtnKind.yellow),
    ]);
    ui.hideHelper();
    final t = await ui.decide(
      '${e.text} Is the “?” bar longer or shorter than ${_theOf(known)}?',
      const ['Longer', 'Shorter'],
    );
    final right = (t == 0) == (e.family == 'CMm');
    final line = right
        ? 'Yes! That one word changes the bar.'
        : 'Read the words again. Which word changed?';
    ui
      ..coachSay(line)
      ..clearControls()
      ..say(line);
    await heard(2000);
    ui.closePanel();
    _metCompare.add(e.family);
    await _solveExtra(e, d);
    return true;
  }

  /// For tests: "What changed?" after [u], with both forms met.
  @visibleForTesting
  Future<bool> whatChangedForTest(Problem u) {
    _metCompare.addAll(const ['CMm', 'CMl']);
    return _whatChanged(u);
  }

  static String _theOf(String s) =>
      RegExp(r'^(all|both|the) ').hasMatch(s) ? s : 'the $s';

  Future<bool> _practice(Problem u, ProblemModel d) async {
    if (!ui.spec.newActions ||
        !(u.band == 'C' || u.band == 'D') ||
        !skills.secure(u.def)) {
      return false;
    }
    _practiceTurn++;
    if (_practiceTurn.isOdd) {
      final qs = whichQuestion(u, d, _random);
      if (qs == null) return false;
      final t = await ui.choose('Which question fits this bar?', [
        for (final q in qs) q.text,
      ]);
      final line = qs[t].fits
          ? 'Yes! That is the question the bar answers.'
          : 'Look at the bar with the “?”. Which thing is it?';
      ui
        ..coachSay(line)
        ..clearControls()
        ..say(line);
      await heard(2000);
      ui.closePanel();
      return true;
    }
    final tf = trueOrFalse(u, d, _random);
    if (tf == null) return false;
    final t = await ui.decide(tf.sentence, const ['True', 'False']);
    final saidTrue = t == 0;
    if (saidTrue == tf.isTrue) {
      if (!tf.isTrue) {
        final p = await ui.choose('Which part isn’t that size?', tf.parts);
        final line = tf.parts[p] == tf.wrongPart
            ? 'Yes! That part isn’t that size.'
            : 'Look at the bars again. Which one is the sentence about?';
        ui
          ..coachSay(line)
          ..clearControls()
          ..say(line);
      } else {
        const line = 'Yes! It is true.';
        ui
          ..coachSay(line)
          ..clearControls()
          ..say(line);
      }
    } else {
      const line = 'Look at the bars again. Is that what they show?';
      ui
        ..coachSay(line)
        ..clearControls()
        ..say(line);
    }
    await heard(2000);
    ui.closePanel();
    return true;
  }

  int _practiceTurn = 0;
  int _cheerTurn = 0;

  /// Point 14: after a right answer, "Therefore, the wall is 45 blocks
  /// tall." shown and said, with no tap; the build goes on by itself.
  // ponytail: a fixed wait, not the end of the spoken line (doc 9's
  // 1,400–5,000 ms rule); wait on the voice once it reports the end.
  ///
  /// With [cheer], a short cheer goes first (Julia's feedback, 29 Dec: a
  /// right answer is cheered before the next question).
  Future<void> _therefore(
    (String, String) frame,
    int answer, {
    bool cheer = false,
  }) async {
    final line = cheer
        ? '${rightCheers[_cheerTurn++ % rightCheers.length]} '
              '${thereforeLine(frame, answer)}'
        : thereforeLine(frame, answer);
    await ui.ask(line);
    ui.say(line);
    await heard(2200);
    if (ui.helper?.text == line) ui.hideHelper();
  }

  /// A problem served beside the build (a twin, a "What changed?" pair):
  /// solved as usual, with the reflection question after a miss, three
  /// tries; it counts as a problem like any other.
  Future<void> _solveExtra(Problem e, ProblemModel d) async {
    final log = session.start(e);
    int? last;
    for (var tries = 0; ; tries++) {
      final v = await _solve(e, model: d, start: last, gap: last != null);
      if (session.attempt(log, v) || tries >= 2) break;
      ui.closePanel();
      await ui.ask(v < e.answer ? d.tooSmall : d.tooBig, const [
        HelperBtn('🔧 Fix it', BtnKind.yellow),
      ]);
      ui.hideHelper();
      last = v;
    }
    session.finishPiece(log, false);
    _learned(e, log);
    ui.closePanel();
  }

  /// Opens the question panel for [e] and waits for an answer (the demo's
  /// `solve`).
  Future<int> _solve(
    Problem e, {
    ProblemModel? model,
    int? start,
    String coach = '',
    bool gap = false,
    VoidCallback? onHelp,
    String go = 'Build',
  }) {
    // each question asks the server's voice again: one slow line must not
    // leave the rest of the town silent (Hard, 30 Dec: a child heard
    // nothing with read aloud on)
    ui.waker?.call();
    final done = Completer<int>();
    final shown = start != null && gap ? start : null;
    ui.plate = model == null
        ? HousePlate(e, shown)
        : ModelPlate(model.plate(shown), e.unit, band: e.band);
    ui.plateOn = true;
    ui.setStrip(
      e.text,
      model != null
          ? e.bars.values.toList()
          : [...e.parts.map((p) => p.label), e.wholeLabel],
    );
    ui.helped = start != null && coach.isNotEmpty;
    ui.coach = start == null ? '' : coach;
    final frame = model?.frame ?? houseFrame(e);
    ui
      ..frame = frame
      ..frameValue = null
      ..frameHidden = false;
    void pick(int v) {
      if (done.isCompleted) return;
      ui.hush();
      if (isNearMiss(v, e.answer)) {
        // the digits swapped: not a math mistake, so the question stays
        // and nothing hears of it (D-2026-12-24-06)
        ui
          ..coachSay(nearMissLine)
          ..say(nearMissLine);
        return;
      }
      done.complete(v);
    }

    final own = model != null ? model.choices(start) : houseChoices(e, start);
    final spec = ui.spec.answerCards;
    final values = spec
        ? mistakeCards(
                e.answer,
                model?.mistakes ?? houseMistakes(e),
                e.band,
                _random,
              ) ??
              own
        : own;
    // every grade types its numbers (D-2026-12-24-06); QST-11's answer
    // cards for bands A–B wait behind their switch, which stays off
    ui.ctrls = tiles && spec
        ? TileCtrls(values, start, e.unit, (v) {
            // a card of the question before, still fading out: not ours
            if (done.isCompleted) return;
            ui.setFrame(frame, v);
            unawaited(wait(420).then((_) => pick(v)));
          }, onHelp)
        : SlotCtrls(
            e.unit,
            start,
            pick,
            (v) => ui.setFrame(frame, v),
            onHelp,
            go: go,
            maxDigits: spec ? padDigitsFor(_biggestAnswer(e)) : 5,
            keyHeight: spec ? padKeyMin : null,
          );
    ui
      ..panelOn = true
      ..change();
    return done.future;
  }

  /// The biggest answer [e]'s piece can have in its band (QST-11's pad).
  int _biggestAnswer(Problem e) {
    final sets = e.def.band(e.band).sets;
    return sets.isEmpty
        ? e.answer
        : sets.map((s) => answerFor(e.family, s)).reduce(math.max);
  }

  Future<({bool taught, int rung, bool clean})> _solveHousePiece(
    Problem e,
    String key,
    int startRung,
  ) async {
    final r = session.start(e);
    final hints = houseHints(e);
    final parts = (e.parts[0].value, e.parts[1].value);
    var a = startRung;
    var misses = 0;
    int? last;
    var lastHelp = DateTime.fromMillisecondsSinceEpoch(0);
    var gapLine = '';
    final gapLines = [
      'Look at the bars. The ${e.parts[0].label} and the ${e.parts[1].label} are stacked up. Does your ${e.wholeLabel} bar reach the top?',
      'The ${e.wholeLabel} is the ${e.parts[0].label} and the ${e.parts[1].label} together. ${e.counts ? 'Which has more?' : 'Which is taller?'}',
    ];
    String coach() => misses > 0
        ? gapLine
        : a == 0
        ? e.def.decidePrompt
        : hints[a - 1];
    void help() {
      final now = _now();
      if (now.difference(lastHelp).inMilliseconds < 2000 && a > 0) {
        ui.say(hints[a - 1]);
        return;
      }
      r.hintsAsked++;
      lastHelp = now;
      if (misses > 0) {
        gapLine = gapLines[gapLine == gapLines[0] ? 1 : 0];
        ui
          ..coachSay(gapLine)
          ..say(gapLine);
      } else {
        a = math.min(3, a + 1);
        ui
          ..coachSay(hints[a - 1])
          ..say(hints[a - 1]);
        if (a == 2) {
          ui.showBond(parts, null, 'hint');
        } else {
          ui.hideBond();
        }
        layoutSite();
      }
    }

    for (;;) {
      if (a == 2 && misses == 0) {
        ui.showBond(parts, null, 'hint');
      } else {
        ui.hideBond();
      }
      final pending = _solve(
        e,
        start: last,
        coach: coach(),
        gap: misses > 0 && last != null,
        onHelp: help,
      );
      layoutSite();
      final i = await _g(pending);
      last = i;
      ui
        ..closePanel()
        ..setPlate(HousePlate(e, i));
      final right = session.attempt(r, i);
      _judged(right);
      if (right || offPiece) await site.place(key, i.toDouble());
      if (right) {
        session.finishPiece(r, false);
        _learned(e, r);
        await _g(_therefore(houseFrame(e), i));
        // "Therefore…" has just said the answer: the cheer is only a cheer
        await ui.ask(misses > 0 ? 'You spotted it and fixed it!' : 'It fits!');
        await heard(1400);
        ui
          ..hideHelper()
          ..hideBond();
        return (taught: false, rung: a, clean: misses == 0 && a == 0);
      }
      misses++;
      if (misses >= 2 || !offPiece) {
        // twice off: work it through together, then build it right
        final steps = houseSteps(e);
        ui
          ..setPlate(HousePlate(e, null))
          ..showBond(parts, null, 'fill');
        layoutSite();
        void fill() => ui
          ..setPlate(HousePlate(e, e.answer))
          ..showBond(parts, e.answer, 'done');
        final f = houseFrame(e);
        await _g(
          ui.spec.helpOrder
              // the design docs' steps: the child types each sum
              ? ui.workSteps(
                  'Let’s do it together.',
                  workedSteps(e, '${f.$1} ${e.answer} ${f.$2}'),
                  'Build it',
                  small: site.screen.height < 700,
                  grade: e.band,
                  onLast: fill,
                )
              : ui.teachSteps('Let’s do it together.', steps, 'Build it', (t) {
                  if (t == steps.length - 1) fill();
                }, small: site.screen.height < 700),
        );
        ui
          ..closePanel()
          ..hideBond();
        layoutSite();
        await site.place(key, e.answer.toDouble());
        session.finishPiece(r, true);
        _learned(e, r);
        return (taught: true, rung: 3, clean: false);
      }
      final short = i < e.answer;
      // "1 block", not "1 blocks"
      final unit = i == 1 && e.unit.length > 2 && e.unit.endsWith('s')
          ? e.unit.substring(0, e.unit.length - 1)
          : e.unit;
      final lines = [
        // doc 3's first-miss words; for blocks "more or fewer", "that many"
        e.counts
            ? 'Hmm, that makes ${withCommas(i)} $unit. Should it be more or fewer?'
            : 'Hmm, the ${e.wholeLabel} is $i $unit now. Should it be taller or shorter?',
        'Do the ${e.parts[0].label} and the ${e.parts[1].label} make ${e.counts ? 'that many' : 'a ${e.wholeLabel} that tall'}? Look at the bars.',
      ];
      final line = lines[_nudge++ % lines.length];
      site.markGap(key, short);
      final p = await _g(
        ui.ask(line, const [
          HelperBtn('🔧 Fix it', BtnKind.yellow),
          HelperBtn('✋ Show me', BtnKind.small),
        ]),
      );
      ui.hideHelper();
      site.markGap(null, false);
      if (p == 1) {
        r.hintsAsked++;
        a = math.max(a, 1);
        gapLine = gapLines[0];
      } else {
        gapLine = '';
      }
    }
  }

  Future<void> _houseDone() async {
    ui.hideChrome();
    final w = site.screen.width, h = site.screen.height;
    final t = safeTop + 10 + 40;
    await site.showOff(w / 2, h * 0.76, math.max(t, h * 0.3));
    _cheer();
    ui
      ..confetti += 1
      ..finished = true
      ..change();
    ui.say('Finished!');
    await heard(2800);
    ui
      ..finished = false
      ..wipe = true
      ..change();
    await wait(190);
    final spec = site.built.asDone(true);
    town
      ..drawHouse(spec, site: false)
      ..ghostAlpha = 1
      ..ghostDy = 0
      ..visible = true
      ..alpha = 1;
    site.visible = false;
    ui.building = false;
    town
      ..focusPlot()
      ..zoomTo(2.2);
    ui
      ..wipe = false
      ..change();
    await town.zoom(false, ms: 1100, out: 1.7);
    town.celebrate(spec);
    _doneHouse = spec;
    _finished('B01');
    session.seeds += 10;
    _grow();
    save();
    await _countSeeds(10);
    final log = session.log;
    // "yourself" only when it is true: no hint asked for on that piece
    final own = log.where(
      (e) =>
          (e.outcome == 'clean' || e.outcome == 'fixed') && e.hintsAsked == 0,
    );
    await ui.ask(
      'Welcome home, Mayor! ${own.length == log.length
          ? 'You worked out the walls, the roof and the chimney yourself!'
          : log.any((e) => e.outcome == 'fixed' && e.hintsAsked == 0)
          ? 'You spotted a mistake and fixed it yourself!'
          : 'You built the whole house, step by step!'}',
      const [HelperBtn('Yay!', BtnKind.yellow)],
    );
    ui.hideHelper();
    if (firstDay) await _firstDay();
    await _afterHouse();
  }

  static const _basketJob = TownJob(
    id: 'basket',
    icon: '🧺',
    title: 'Fill your welcome basket',
    place: 'At your house',
    fromDay: 1,
    who: 'Bramble',
    whoPic: '🦊',
  );

  /// Where the basket and the child's own word put the start, -1 to 1.
  @visibleForTesting
  int? placed;

  @visibleForTesting
  Future<void> runFirstDay() => _firstDay();

  Future<void> _firstDay() async {
    // the welcome basket: where to start, with nothing put right
    var line = 'We made you a welcome basket, Mayor! Can you fill it?';
    ui.say(line);
    await ui.ask(line, const [HelperBtn('Let’s fill it!', BtnKind.yellow)]);
    ui.hideHelper();
    final answers = <({bool right, int ms})>[];
    final qs = lastRound = basketRound(band, _random, upToTen: skills.upToTen);
    final filled = Completer<void>();
    ui.openSheet(
      (_) => JobRoundSheet(
        job: _basketJob,
        questions: qs,
        basket: true,
        say: ui.say,
        onAnswer: (right, ms) => answers.add((right: right, ms: ms)),
        onDone: (_) {
          if (!filled.isCompleted) filled.complete();
        },
      ),
      tall: true,
    );
    await filled.future;
    await ui.closeSheet();

    // how it felt: the child's own word nudges it too
    line = 'How did that feel, Mayor?';
    ui.say(line);
    final felt = await ui.ask(line, const [
      HelperBtn('Too easy', BtnKind.white),
      HelperBtn('Just right', BtnKind.yellow),
      HelperBtn('Tough', BtnKind.white),
    ]);
    final reply = switch (felt) {
      0 => 'Ooh, a clever mayor! I’ll make the next ones a bit trickier.',
      2 => 'Thanks for telling me! We’ll take it step by step.',
      _ => 'Just right! Let’s keep it that way.',
    };
    ui.say(reply);
    await ui.ask(reply, const [HelperBtn('OK!', BtnKind.yellow)]);
    ui.hideHelper();
    final step =
        (basketStep(answers) +
                (felt == 0
                    ? 1
                    : felt == 2
                    ? -1
                    : 0))
            .clamp(-1, 1);
    placed = step;
    skills.nudge(step);
    save();

    // Ollie's post: a short round
    line = 'Ollie the otter has the post! Can you help him sort it?';
    ui.say(line);
    await ui.ask(line, const [HelperBtn('Let’s sort it', BtnKind.yellow)]);
    ui.hideHelper();
    await _jobRound(townJobs.firstWhere((j) => j.id == 'post'));

    // Maria's garden: a present, no maths
    town.focusPlot();
    await wait(400);
    line = 'Maria planted flowers all around your house. Welcome, Mayor!';
    ui.say(line);
    _deed('garden');
    save();
    await ui.ask(line, const [HelperBtn('Thank you, Maria!', BtnKind.yellow)]);
    ui.hideHelper();

    line = 'What a first day, Mayor! Now look around your town.';
    ui.say(line);
    await ui.ask(line, const [
      HelperBtn('Look around my town', BtnKind.yellow),
    ]);
    ui.hideHelper();
  }

  /// What the child hears and feels when an answer is checked: a bright
  /// note and a light tap for a right one (it follows the app's sound
  /// setting). A miss is silent and still: the spec allows no sound sting
  /// and no haptic on a wrong answer (WRG-01; J10, wrong answer).
  void _judged(bool right) {
    if (!right) return;
    AuraSound.right();
    AuraHaptics.snap();
  }

  /// A build finished, or a crop picked: the big moment.
  void _cheer() {
    AuraSound.celebrate();
    AuraHaptics.win();
  }

  Future<void> _countSeeds(int n) async {
    ui
      ..seedFloat = n
      ..seedFloatSeq += 1
      ..change();
    final from = session.seeds - n;
    await game.tweens.run(900, (t) {
      ui
        ..seeds = (from + n * t).round()
        ..change();
    });
  }

  // ── the rest of the day: free building, then sunset ──

  /// The bar at the top: how much of everything there is to build stands.
  /// Full only when all of it does. [and]: one just finished.
  void _grow([String? and]) {
    final all = {'B01', for (final c in content.catalog) c.id};
    final stands = all.where((id) => id == and || state.built.contains(id));
    ui.growth = 2 * stands.length / all.length;
  }

  /// A build is finished: it counts for today, for the week's stars, and
  /// for good.
  void _finished(String id) {
    // a home for a new family is one of today's jobs
    if (id.startsWith('B02')) {
      _jobsDone.add('home');
      _deed('home');
    }
    if (id == 'B01') _deed('house');
    state.built.add(id);
    _builds.add((id: id, at: _now().millisecondsSinceEpoch));
    state.buildsDone = _builds.length;
    _builtIds.add(id);
  }

  /// With the house built the day is the child's own, until sunset.
  /// [arriving]: the house was built on an earlier visit, so no telling
  /// them the sun is high; and if night fell earlier today it is still
  /// night.
  Future<void> _afterHouse({bool arriving = false}) async {
    if (_night) {
      ui
        ..sunset = true
        ..goodnight = true
        ..change();
      return;
    }
    if (_played < dayLength) {
      final restLeft = _restedAt == null
          ? Duration.zero
          : restFor - _now().difference(_restedAt!);
      if (arriving && _rested && restHalfway && restLeft > Duration.zero) {
        // the rest isn't over: the town sleeps on (Hard, 30 Dec: going
        // Home and back in skipped it)
        ui
          ..resting = true
          ..goodnight = true
          ..change();
        ui.say(
          'Rest time, Mayor! Come back a little later to finish your day '
          'in $townName.',
        );
        return;
      }
      if (arriving && _rested && restHalfway) {
        // back from today's rest (the demo's RST-03)
        await ui.ask(
          'Welcome back, Mayor! The sun is still up. Let’s finish our day!',
          const [HelperBtn('OK!', BtnKind.yellow)],
        );
        ui.hideHelper();
      } else if (!arriving) {
        await ui.ask(
          'The sun is still high! Tap Build to choose what to make next.',
          const [HelperBtn('OK!', BtnKind.yellow)],
        );
        ui.hideHelper();
      }
      _freePlay = true;
      _signsTalk = true;
      if (!visiting) {
        _busy = true;
        if (arriving) await _levelMorning();
        await _festival();
        _busy = false;
      }
      while (!_disposed && (_played < dayLength || _busy)) {
        if (_restDue) {
          await _rest();
          return;
        }
        await wait(1000);
      }
      if (_disposed) return;
      _freePlay = false;
      _busy = true;
      await ui.ask(
        'It’s getting dark in $townName. Time to rest, Mayor!',
        const [HelperBtn('OK', BtnKind.yellow)],
      );
      _busy = false;
    }
    ui
      ..hideHelper()
      ..sunset = true
      ..change();
    final next = content.catalog.firstWhere(
      (e) =>
          !state.built.contains(e.id) &&
          e.id != 'B01' &&
          (e.region == 'any' || state.explored.contains(e.region)),
      orElse: () => content.catalog[1],
    );
    // what's next, by name: its reason alone ("So everyone can cross the
    // river.") read as if it were done already (Hard, 30 Dec)
    final tomorrow =
        'Tomorrow, how about the ${next.name.toLowerCase()}? ${next.why}';
    final done = Completer<void>();
    ui.openSheet(
      (_) => SunsetSheet(
        town: townName,
        built: [for (final id in _builtIds) _buildLabel(id)],
        tomorrow: tomorrow,
        onGoodnight: () => done.complete(),
      ),
    );
    ui.say(
      [
        'Today in $townName.',
        for (final l in SunsetSheet.linesFor(townName, [
          for (final id in _builtIds) _buildLabel(id),
        ], tomorrow))
          l.line,
        'Time to rest, Mayor. See you tomorrow!',
      ].join(' '),
    );
    await done.future;
    await ui.closeSheet();
    _night = true;
    _deed('night');
    _trickyOn = null; // goodnight takes the "Tricky one" bubble (doc 6)
    save();
    ui
      ..goodnight = true
      ..change();
    ui.say('Goodnight, Mayor!');
  }

  /// Halfway through the day, with nothing in hand: time for the rest.
  bool get _restDue =>
      restHalfway &&
      !_rested &&
      !_busy &&
      _freePlay &&
      _played * 2 >= dayLength &&
      !ui.building &&
      !ui.sheetOpen &&
      !ui.placeBar &&
      ui.helper == null;

  /// The rest (the demo's split day): the sun stays up, the clock stops,
  /// and the day goes on when the child comes back.
  Future<void> _rest() async {
    _busy = true;
    _freePlay = false;
    await ui.ask(
      'Great work, Mayor! Let’s rest and finish the day later. '
      'The town will keep the sun up for you.',
      const [HelperBtn('Rest now', BtnKind.yellow)],
    );
    ui.hideHelper();
    _rested = true;
    _restedAt = _now();
    _clock.stop();
    save();
    ui
      ..resting = true
      ..goodnight = true
      ..change();
    ui.say(
      'Rest time, Mayor! Come back later to finish your day in $townName.',
    );
    _busy = false;
  }

  /// The grown-ups' report (after holding the button for three seconds).
  Future<void> report() async {
    final done = Completer<void>();
    ui
      ..grown = true
      ..openSheet(
        (_) => ReportSheet(
          town: townName,
          session: session,
          content: content,
          strategies: _strategies,
          wholeOrPart: _wholeOrPart,
          onDone: () => done.complete(),
          onLeave: onLeaveTown,
          leaveLabel: townIsHome ? 'Family area' : 'Leave the town',
        ),
        tall: true,
      );
    await done.future;
    await ui.closeSheet();
    ui
      ..grown = false
      ..change();
  }

  // ── choosing and placing the next build ──

  bool canPlace(CatalogItem e) =>
      !state.built.contains(e.id) &&
      !state.onMap.contains(e.id) &&
      (e.region == 'any' || state.explored.contains(e.region));

  Future<void> _buildMenu() async {
    for (;;) {
      final pick = Completer<MenuPick?>();
      var road = false;
      ui.openSheet(
        (_) => BuildMenuSheet(
          flow: this,
          tab: _menuTab,
          onPick: (p) {
            if (!pick.isCompleted) pick.complete(p);
          },
          onRoad: () {
            road = true;
            if (!pick.isCompleted) pick.complete(null);
          },
        ),
        tall: true,
      );
      final e = await pick.future;
      await ui.closeSheet();
      if (road) return drawRoad();
      if (e == null) return;
      _menuTab = e.tab;
      if (e.learn && !(await _learn(e.item))) continue;
      if (e.item.id.startsWith('B02')) {
        // a new family is coming: their home is the child's to place
        final line =
            'The ${nextFamily()} family is moving to $townName! Where should '
            'their home go?';
        ui.say(line);
        _placeIntro = line;
      }
      final t = await _place(e.item, e.from, e.drag);
      _placeIntro = null;
      if (t == null) continue;
      final n = e.item;
      final r = town.addPlaced(n.id, n.art, t.i, t.j, n.tilesW, n.tilesH);
      r.sprite = 'cat-${n.art}-site';
      r.pieces = n.pieces.length;
      state.onMap.add(n.id);
      save();
      final stop = town.construction(r.i, r.j, r.w, r.h);
      final a = await ui.ask(
        'Great spot for the ${n.name.toLowerCase()}! Shall we build it now?',
        const [
          HelperBtn('Later', BtnKind.white),
          HelperBtn('Let’s build', BtnKind.yellow),
          HelperBtn('✋ Move it', BtnKind.small),
        ],
      );
      ui.hideHelper();
      stop();
      if (a == 1) await _buildPlaced(r);
      if (a == 2) await _moveSite(r, n);
      return;
    }
  }

  /// What the placing bar says first, for a home a family is waiting for.
  String? _placeIntro;

  /// The families who move in, one for each new home (the demo's).
  static const families = ['Lee', 'Okafor', 'Patel', 'Rossi', 'Nguyen'];

  /// The family the next new home is for.
  String nextFamily() {
    final homes = state.built.where((b) => b.startsWith('B02')).length;
    return families[homes % families.length];
  }

  Future<bool> _learn(CatalogItem e) async {
    final pick = Completer<bool>();
    ui.openSheet(
      (_) => LearnSheet(
        item: e,
        flow: this,
        onBack: () => pick.complete(false),
        onPlace: () => pick.complete(true),
      ),
      tall: true,
    );
    ui.say('${e.name}. ${e.about} ${e.why}');
    final r = await pick.future;
    await ui.closeSheet();
    return r;
  }

  void _tapPlaced(Placed e) => _only(() async {
    final t = content.item(e.id);
    if (e.done) {
      final crop = content.cropOf(e.id);
      if (crop == null) {
        await _buildCard(e, t);
      } else if (e.ready) {
        await _pick(e, t, crop);
      } else {
        // still growing: say so, and how far along
        final line = (e.crop ?? 0) < 1
            ? 'The ${crop.name} have just come up. They need a little longer.'
            : 'The ${crop.name} are nearly ready to pick!';
        unawaited(ui.ask(line));
        unawaited(
          wait(2600).then((_) {
            if (ui.helper?.text == line) ui.hideHelper();
          }),
        );
      }
      return;
    }
    final stop = town.construction(e.i, e.j, e.w, e.h);
    final r = await ui.ask(
      'The ${t.name.toLowerCase()} is waiting. Shall we build it?',
      const [
        HelperBtn('Later', BtnKind.white),
        HelperBtn('Let’s build', BtnKind.yellow),
        HelperBtn('✋ Move it', BtnKind.small),
      ],
    );
    ui.hideHelper();
    stop();
    if (r == 1) await _buildPlaced(e);
    if (r == 2) await _moveSite(e, t);
  });

  /// A build not finished yet can go somewhere else (Hard, 30 Dec: a
  /// bridge put down in the wrong place stayed there): the child places
  /// it again, and keeps what is built of it.
  Future<void> _moveSite(Placed e, CatalogItem t) async {
    final from = town.placedBounds(e).center;
    town.placed.remove(e);
    final to = await _place(t, from, false);
    if (to == null) {
      town.placed.add(e);
      return;
    }
    town.addPlaced(e.id, e.art, to.i, to.j, e.w, e.h)
      ..sprite = e.sprite
      ..pieces = e.pieces
      ..stage = e.stage;
    AuraSound.snap();
    save();
  }

  // placing: the ghost follows the finger, tile by tile
  ({int di, int dj})? _grab;
  Completer<({int i, int j})?>? _placeDone;

  Future<({int i, int j})?> _place(
    CatalogItem t,
    Offset? from,
    bool dragging,
  ) async {
    await game.sprites.loadBuilding(t.art);
    final w = t.tilesW, h = t.tilesH;
    final p = from ?? Offset(town.screen.width / 2, town.screen.height * 0.45);
    final at = town.tileAt(p);
    var m = (i: at.i - w ~/ 2, j: at.j - h ~/ 2);
    if (!dragging) {
      found:
      for (var k = 0; k < 10; k++) {
        for (var n = -k; n <= k; n++) {
          for (var r = -k; r <= k; r++) {
            if (math.max(n.abs(), r.abs()) == k &&
                town.fits(m.i + n, m.j + r, w, h)) {
              m = (i: m.i + n, j: m.j + r);
              break found;
            }
          }
        }
      }
    }
    final ghost = PlacingGhost(t.art, m.i, m.j, w, h)
      ..fits = town.fits(m.i, m.j, w, h);
    town.placing = ghost;
    void bar(bool buttons) {
      // dropped where it can't stand: after a moment, Bramble says why
      // (Hard, 30 Dec), once for that spot
      _placeHint?.cancel();
      if (buttons && !ghost.fits && !_wildUnder(ghost)) {
        _placeHint = Timer(const Duration(milliseconds: 1500), () {
          if (_disposed || town.placing != ghost || ghost.fits) return;
          ui.say(_noFit);
        });
      }
      ui
        ..placeBar = true
        ..placeButtons = buttons
        // trees in the way can be cleared: Place here is live then too
        ..placeFits = ghost.fits || _wildUnder(ghost)
        ..placeTip = !buttons
            ? '👆 Drag it to a green spot'
            : ghost.fits
            ? _placeIntro ?? 'Here? Or drag it somewhere else.'
            : _wildUnder(ghost)
            ? 'Trees grow here. Tap Place here to clear them!'
            : _noFit
        ..change();
    }

    final done = Completer<({int i, int j})?>();
    _placeDone = done;
    _grab = dragging ? (di: w ~/ 2, dj: h ~/ 2) : null;
    if (_grab != null) town.dragEnabled = false;
    bar(!dragging);
    ui
      ..onPlaceBack = () {
        if (!done.isCompleted) done.complete(null);
      }
      ..onPlaceHere = () {
        if (ghost.fits) {
          AuraSound.snap();
          AuraHaptics.snap();
          if (!done.isCompleted) done.complete((i: ghost.i, j: ghost.j));
        } else if (_wildUnder(ghost)) {
          if (!_clearing) unawaited(_offerClear(ghost, bar));
        } else {
          _placeHint?.cancel();
          ui
            ..placeTip = _noFit
            ..placeNudge += 1
            ..change();
          ui.say(_noFit);
        }
      };
    _placeBar = bar;
    final result = await done.future;
    _placeHint?.cancel();
    _placeDone = null;
    _placeBar = null;
    _grab = null;
    town
      ..dragEnabled = true
      ..placing = null;
    ui
      ..placeBar = false
      ..change();
    return result;
  }

  void Function(bool)? _placeBar;
  Timer? _placeHint;

  /// Why a building can't stand where it was dropped.
  static const _noFit =
      'Something is already there. Drag it to an empty green spot.';

  /// Trees stand where [g] is, and clearing them would let it stand there.
  bool _wildUnder(PlacingGhost g) =>
      town.toClear(g.i, g.j, g.w, g.h)?.isNotEmpty ?? false;

  bool _clearing = false;

  /// Trees are in the way: the fox offers to clear them, and one of
  /// Benny's questions does it. The ground stays cleared, and the build
  /// can stand there.
  Future<void> _offerClear(PlacingGhost g, void Function(bool) bar) async {
    final wild = town.toClear(g.i, g.j, g.w, g.h);
    if (wild == null || wild.isEmpty) return;
    _clearing = true;
    ui
      ..placeBar = false
      ..change();
    const line =
        'Trees grow here. Shall we clear a space? Answer Benny’s question '
        'to clear it!';
    ui.say(line);
    final go = await ui.ask(line, const [
      HelperBtn('Not now', BtnKind.white),
      HelperBtn('Clear it!', BtnKind.yellow),
    ]);
    ui.hideHelper();
    var cleared = false;
    if (go == 1) {
      const job = TownJob(
        id: 'clear',
        icon: '🪓',
        title: 'Clear a space',
        place: 'With Benny the builder',
        fromDay: 1,
        who: 'Benny',
        whoPic: '🧔',
        questions: 1,
        pays: false,
      );
      final qs = lastRound = _roundFor(job);
      final done = Completer<JobRoundResult>();
      ui.openSheet(
        (_) => JobRoundSheet(
          job: job,
          questions: qs,
          say: (t) => ui.say(t, voice: townVoiceOf(job.who)),
          onDone: (r) {
            if (!done.isCompleted) done.complete(r);
          },
        ),
        tall: true,
      );
      final r = await done.future;
      await ui.closeSheet();
      cleared = !r.left;
    }
    if (_disposed) return;
    if (cleared) {
      town.clearWild(wild, fade: true);
      g.fits = town.fits(g.i, g.j, g.w, g.h);
      save();
      AuraSound.snap();
      AuraHaptics.snap();
      _tell('The trees are cleared! There’s room to build now.');
    }
    _clearing = false;
    ui
      ..placeBar = true
      ..change();
    bar(true);
  }

  /// A finger went down on the map while a building is being placed.
  void placePointerDown(Offset p) {
    if (_road != null) {
      _fingers++;
      if (_fingers > 1) {
        // a second finger: this is a zoom, not a road
        if (!_pinching) {
          _dropStroke();
          _roadState();
        }
        _pinching = true;
        return;
      }
      if (_pinching) return;
      return _roadAt(p, start: true);
    }
    // the fox is asking about the trees: the build stays put till then
    if (_clearing) return;
    final g = town.placing;
    if (g == null || _placeDone == null) return;
    final n = town.tileAt(p);
    if (n.i >= g.i - 1 &&
        n.i < g.i + g.w + 1 &&
        n.j >= g.j - 1 &&
        n.j < g.j + g.h + 1) {
      _grab = (di: n.i - g.i, dj: n.j - g.j);
      town.dragEnabled = false;
      _placeBar?.call(false);
    }
  }

  void placePointerMove(Offset p) {
    if (_road != null) {
      // only a finger that went down on the map draws: one on Undo or
      // Done that slid a little laid a stray tile under the button, a road
      // joining nothing, and Done never let go (Vishal, 31 Dec)
      if (_pinching || _fingers == 0) return;
      return _roadAt(p);
    }
    if (_clearing) return;
    final g = town.placing, grab = _grab;
    if (g == null || grab == null) return;
    final n = town.tileAt(p);
    final i = n.i - grab.di, j = n.j - grab.dj;
    if (i != g.i || j != g.j) {
      g
        ..i = i
        ..j = j
        ..fits = town.fits(i, j, g.w, g.h);
    }
  }

  void placePointerUp() {
    if (_road != null) {
      // a finger lifting off a button never touched the map
      if (_fingers == 0) return;
      _fingers--;
      if (_pinching) {
        // the zoom ends when the last finger lifts
        if (_fingers == 0) _pinching = false;
        return;
      }
      return _roadUp();
    }
    if (_clearing) return;
    if (_grab == null || town.placing == null) return;
    _grab = null;
    town.dragEnabled = true;
    _placeBar?.call(true);
  }

  // ── building something from the catalogue (the demo's `Fp`) ──

  (Placed, double Function())? _washOn;

  /// The wash has faded: it is taken away (its clouds stop drifting).
  void _dropWash() => unawaited(
    wait(500).then((_) {
      if (!ui.washOn && !_disposed) {
        ui
          ..wash = null
          ..change();
      }
    }),
  );
  Future<void> Function()? _restage;

  /// The panel's height changed during a build: the screen says so, and
  /// the picture and plate take up the room there is.
  void panelChanged() {
    if (_restage == null) return;
    // once it has settled: the panel resizes over a few frames
    _restageTimer?.cancel();
    _restageTimer = Timer(
      const Duration(milliseconds: 140),
      () => _restage?.call(),
    );
  }

  Timer? _restageTimer;

  void _wash(Placed p, double radius) {
    final b = town.placedBounds(p);
    final was = ui.wash;
    // told only when it moves: this runs every frame of a build
    if (was != null &&
        (was.center - b.center).distance < 0.5 &&
        (was.radius - radius).abs() < 0.5) {
      return;
    }
    ui.wash = (center: b.center, radius: radius);
    ui.change();
  }

  Future<void> _setArt(Placed p, String sprite, {bool bounce = true}) async {
    await game.sprites.load(sprite);
    p.sprite = sprite;
    if (bounce) {
      await game.tweens.run(
        320,
        (e) => p.scaleY = 0.9 + 0.1 * math.sin(e * math.pi / 2),
      );
    }
    p.scaleY = 1;
  }

  /// Frames [p] so it fills [size] px at ([fx], [fy]) of the screen.
  Future<void> _frame(Placed p, double fx, double fy, double size) async {
    var o = town.scale;
    for (var e = 0; e < 2; e++) {
      await town.lookAt(p.i, p.j, p.w, p.h, toScale: o, fy: fy, fx: fx);
      final b = town.placedBounds(p);
      final s = math.max(b.width, b.height * 1.1);
      if (s < 4) break;
      o = (o * size / s).clamp(0.6, 3.2);
    }
    await town.lookAt(p.i, p.j, p.w, p.h, toScale: o, fy: fy, fx: fx);
  }

  Future<void> _buildPlaced(Placed e) async {
    final t = content.item(e.id);
    await game.sprites.loadBuilding(t.art);
    final after = await _buildSteps(e, t);
    if (after != null) {
      state.onMap.remove(t.id);
      final family = t.id.startsWith('B02') ? nextFamily() : null;
      _finished(t.id);
      save();
      if (family != null) {
        final line =
            'The $family family has moved in! “Thank you, Mayor! We love '
            'our new home.”';
        ui.say(line);
        await ui.ask(line, const [
          HelperBtn('Welcome to town!', BtnKind.yellow),
        ]);
      } else {
        await ui.ask(
          'The ${t.name.toLowerCase()} is finished! ${t.why}',
          const [HelperBtn('Yay!', BtnKind.yellow)],
        );
      }
      ui.hideHelper();
      await after();
      town.fogVisible = true;
      _offerTricky(e);
      await _openLands();
    } else {
      final line =
          'The ${t.name.toLowerCase()} will wait for you. Tap it to keep building.';
      unawaited(ui.ask(line));
      unawaited(
        wait(2600).then((_) {
          if (ui.helper?.text == line) ui.hideHelper();
        }),
      );
    }
  }

  /// A crop is ready: the fox asks, a question is worked, and the crop is
  /// picked for seeds. New sprouts come up in its place.
  Future<void> _pick(Placed e, CatalogItem t, CropDef crop) async {
    final r = await ui.ask(
      'The ${crop.name} are ready! Shall we pick them?',
      const [
        HelperBtn('Later', BtnKind.white),
        HelperBtn('Let’s pick', BtnKind.yellow),
      ],
    );
    ui.hideHelper();
    if (r != 1) return;
    final after = await _buildSteps(e, t, pick: crop);
    if (after != null) {
      await ui.ask(
        'A basket of fresh ${crop.name}! New ones are growing already.',
        const [HelperBtn('Yay!', BtnKind.yellow)],
      );
      ui.hideHelper();
      await after();
      town.fogVisible = true;
    } else {
      final line = 'The ${crop.name} will wait. Tap the patch to pick them.';
      unawaited(ui.ask(line));
      unawaited(
        wait(2600).then((_) {
          if (ui.helper?.text == line) ui.hideHelper();
        }),
      );
    }
  }

  String _art(String art, String pieceId, [String v = '']) =>
      'cat-$art-$pieceId${v.isEmpty ? '' : '-$v'}';

  /// Works [t] through its pieces, a question each. With [pick] it is
  /// the one question that picks the crop on a finished build instead:
  /// the same stage and lesson, nothing built.
  Future<Future<void> Function()?> _buildSteps(
    Placed t,
    CatalogItem n, {
    CropDef? pick,
  }) async {
    final picking = pick != null;
    final defs = picking
        ? [pick.problems[t.picked % pick.problems.length]]
        : content.piecesOf(n.id);
    final c = defs.length;
    final l = n.art;
    final title = picking ? defs.single.piece : n.name;
    ui
      ..building = true
      ..buildLite = true
      ..change();
    // the signs and clouds go out with the rest of the town
    town.calmAround(t, true);
    final f = town.screen.width, p = town.screen.height;
    // the picture in the middle of the space above the question, the bar
    // plate under it (BuildStage)
    var stage = BuildStage.of(town.screen, safeTop, 0);
    ui.stage = stage;
    await _frame(
      t,
      stage.centre.dx / f,
      stage.centre.dy / p,
      stage.radius * BuildStage.artFill,
    );
    var radius = stage.radius;
    _washOn = (t, () => radius);
    ui
      ..washOn = true
      ..change();
    // a taller panel (a long question, a hint) leaves less room: the
    // picture and the plate move up together, gently
    var moving = false, again = false;
    Future<void> restage() async {
      if (moving) {
        again = true;
        return;
      }
      moving = true;
      do {
        again = false;
        final next = BuildStage.of(town.screen, safeTop, ui.panelHeight);
        if (next.sameAs(stage)) break;
        final from = radius;
        // one short move: the same picture, a little bigger or smaller
        final k = (town.scale * next.radius / stage.radius).clamp(0.6, 3.2);
        stage = next;
        ui
          ..stage = next
          ..change();
        unawaited(
          game.tweens.run(380, (e) => radius = lerp(from, next.radius, e)),
        );
        await town.lookAt(
          t.i,
          t.j,
          t.w,
          t.h,
          toScale: k,
          fx: next.centre.dx / f,
          fy: next.centre.dy / p,
          ms: 380,
        );
      } while (again && !_disposed);
      moving = false;
    }

    _restage = restage;
    // no miss in any piece, from the first (doc 3: the "Tricky one")
    var clean = !picking && t.stage == 0;
    _cleanBuild = false;
    var rungs = 0;
    var practised = false; // QST-28: once a build
    var firstCheck = !session.checks.any((k) => k.id.startsWith(n.id));
    _armLeave();
    ui.onBack = () => _takeBreak(n.name);
    try {
      for (var r = picking ? 0 : t.stage; r < c; r++) {
        final check = picking || !ui.spec.siteChecks
            ? null
            : content.checkBefore(defs[r].id, band);
        if (check != null && !session.checks.any((k) => k.id == check.id)) {
          ui.stepCheck(n.name, r, c);
          session.checks.add(await _g(_siteCheck(check, firstCheck)));
          firstCheck = false;
        }
        if (ui.spec.sideLessons) await _g(_sideLessonsDue());
        final at = skills.next(defs[r]);
        final u = makeProblem(
          defs[r],
          at.band,
          gentle: at.gentle,
          // QST-27: the numbers always change
          avoid: ui.spec.variety ? _lastSlots[defs[r].id] : null,
          rnd: _random,
        );
        _lastSlots[u.def.id] = u.slots;
        lastServed = u;
        // QST-22: a story that breaks the wording rules is reported as an
        // app error (a piece's numbers all share its one story, so other
        // numbers wouldn't help; the content test stops such a bank
        // shipping). The child's build goes on.
        if (ui.spec.bankChecks && !servable(u.text, u.band)) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: StateError(
                'town story ${u.def.id}/${u.band} does not pass the bank checks '
                '(${content.bankVersion})',
              ),
              library: 'town',
            ),
          );
        }
        final d = modelFor(u);
        ui.step(title, r, c);
        final log = session.start(u);
        int? last;
        var coach = '';
        var misses = 0;
        var ladder = 0;
        var taught = false;
        // Help on the keys: the model's hints, one more at each tap (Hard,
        // 30 Dec: it was grey on every piece's question)
        var helpRung = -1;
        void help() {
          if (d.hints.isEmpty) return;
          log.hintsAsked++;
          // every hint given and Help asked again: the answer, so the child
          // can type it and go on (Julia, 30 Dec: "give them the solution")
          final out = helpRung >= d.hints.length - 1 && d.steps.isNotEmpty;
          helpRung = math.min(d.hints.length - 1, helpRung + 1);
          final line = out
              ? 'Here is how: ${d.steps.last} Type ${u.answer}.'
              : d.hints[helpRung];
          if (out) taught = true;
          ui
            ..coachSay(line)
            ..say(line, asked: true);
        }

        for (;;) {
          final v = await _g(
            _solve(
              u,
              model: d,
              start: last,
              coach: coach,
              gap: last != null,
              go: picking ? 'Pick' : 'Build',
              onHelp: help,
            ),
          );
          if (session.attempt(log, v)) break;
          misses++;
          clean = false;
          final o = v < u.answer ? 'short' : 'long';
          final off = _art(l, defs[r].id, o);
          if (!picking && game.sprites.has(off)) await _setArt(t, off);
          ui.closePanel();
          if (ui.spec.helpOrder) {
            // QST-16: the help the mistake sets, in 6.6.2's order
            final h = await _g(
              _helpAfterMiss(
                u,
                d,
                v,
                ladder,
                taught,
                small: p < 700,
                done: picking ? 'Pick them' : 'Build it',
              ),
            );
            ladder = h.ladder;
            taught = h.taught;
            coach = h.coach;
            if (h.shown) log.hintsAsked++;
            last = v;
            if (taught) break;
            continue;
          }
          if (misses >= 2) {
            await _g(
              ui.teachSteps(
                'Let’s work it out together.',
                d.steps,
                picking ? 'Pick them' : 'Build it',
                (_) {},
                small: p < 700,
              ),
            );
            taught = true;
            break;
          }
          final pick = await _g(
            ui.ask(o == 'short' ? d.tooSmall : d.tooBig, const [
              HelperBtn('🔧 Fix it', BtnKind.yellow),
              HelperBtn('✋ Show me', BtnKind.small),
            ]),
          );
          ui.hideHelper();
          if (pick == 1) {
            log.hintsAsked++;
            rungs = math.min(2, rungs + 1);
            coach = d.hints[rungs];
          } else {
            coach = d.hints[0];
          }
          last = v;
        }
        ui.setPlate(ModelPlate(d.plate(u.answer), u.unit, band: u.band));
        session.finishPiece(log, taught);
        _learned(u, log);
        // worked steps already end on the answer sentence
        if (!taught) await _g(_therefore(d.frame, u.answer, cheer: true));
        // QST-28: practice on the finished model, after the credit is
        // kept (it changes none)
        if (u.family == 'CMm' || u.family == 'CMl') {
          _metCompare.add(u.family);
        }
        if (!taught && misses == 0 && !practised) {
          practised = await _g(_whatChanged(u)) || await _g(_practice(u, d));
        }
        if (!picking) {
          final stageArt = _art(l, defs[r].id);
          await _setArt(
            t,
            r + 1 < c && game.sprites.has(stageArt)
                ? stageArt
                : r + 1 < c
                ? 'cat-$l-site'
                : 'cat-$l',
          );
          t.stage = r + 1;
        }
        save();
        ui.closePanel();
        await wait(500);
      }
    } on LeftBuild {
      _disarmLeave();
      _restage = null;
      ui
        ..onBack = null
        ..closePanel()
        ..hideChrome()
        ..hideHelper()
        ..siteCheckOn = false
        // the check left part-way goes for good: nothing of it stays to
        // catch a tap on the town
        ..siteCheck = null
        ..pickHook = null
        ..washOn = false
        ..building = false
        ..buildLite = false
        ..change();
      _dropWash();
      _washOn = null;
      town
        ..calmAround(t, false)
        ..badgesVisible = true
        ..fogVisible = true;
      if (!picking) {
        final a = t.stage > 0 ? _art(l, defs[t.stage - 1].id) : 'cat-$l-site';
        await _setArt(
          t,
          game.sprites.has(a) ? a : 'cat-$l-site',
          bounce: false,
        );
      }
      await town.lookAt(t.i, t.j, t.w, t.h, toScale: 1.4, fy: 0.5);
      return null;
    }
    // back out to the town, when the child has seen what they made
    Future<void> out() async {
      _washOn = null;
      ui
        ..washOn = false
        ..building = false
        ..buildLite = false
        ..change();
      _dropWash();
      town
        ..calmAround(t, false)
        ..badgesVisible = true;
      await town.lookAt(t.i, t.j, t.w, t.h, toScale: 1.4, fy: 0.5);
    }

    // the picture steps forward, into the middle of the screen
    Future<void> forward() async {
      final y = math.min(f / 2 - 16, f * 0.42);
      final h = radius;
      final grow = Stopwatch()..start();
      _washOn = (
        t,
        () => h + (y - h) * math.min(1.0, grow.elapsedMilliseconds / 900),
      );
      await _frame(t, 0.5, 0.6, f * 0.6);
      radius = y;
      _washOn = (t, () => radius);
    }

    if (picking) {
      _disarmLeave();
      ui
        ..onBack = null
        ..hideChrome();
      _restage = null;
      await forward();
      // the full beds go, new sprouts come up in their place
      ui.say('Picked!');
      await game.tweens.run(900, (e) => t.pick = e, Ease.inOutCubic);
      t
        ..crop = 0
        ..pick = 0
        ..picked += 1;
      _cheer();
      ui
        ..confetti += 1
        ..change();
      await wait(700);
      session.seeds += pick.seeds;
      await _countSeeds(pick.seeds);
      save();
      return out;
    }
    _disarmLeave();
    ui
      ..onBack = null
      ..hideChrome();
    t.done = true;
    _cleanBuild = clean;
    // a patch is planted as it is finished: its beds take the place of
    // the finished picture, and start to grow
    if (content.cropOf(n.id) != null) {
      t
        ..crop = 0
        ..beds = 0;
      unawaited(game.tweens.run(600, (e) => t.beds = e, Ease.inOutCubic));
    }
    _restage = null;
    await forward();
    _cheer();
    ui
      ..confetti += 1
      ..finished = true
      ..change();
    ui.say('Finished!');
    await heard(2800);
    ui
      ..finished = false
      ..change();
    session.seeds += n.seeds;
    await _countSeeds(n.seeds);
    // out of what is built, this one counted in (it is written down as
    // finished by the one who asked for it)
    _grow(n.id);
    ui.change();
    save();
    return out;
  }

  // ── site checks: readying the materials (tens and ones) ──

  Future<SiteCheckLog> _siteCheck(SiteCheck e, bool first) async {
    final set = first ? e.firstPlay : e.sets[_random.nextInt(e.sets.length)];
    final log = SiteCheckLog(e.id, e.format);
    try {
      switch (e.format) {
        case 'F13' when set.inOrder != null:
          await _orderCarts(set, log, e.materials);
        case 'F13':
          await _compareCarts(set, log, e.materials);
        case 'F15':
          await _nextPeg(set, log);
        default:
          await _bundlePlanks(set, log, e.materials);
      }
    } finally {
      ui
        ..closePanel()
        ..siteCheckOn = false
        ..change();
      await wait(300);
      ui
        ..siteCheck = null
        ..change();
    }
    return log;
  }

  void _showCheck(WidgetBuilder b) {
    // put in clear first, then faded up on the next frame: set together,
    // the scene would pop in at full strength
    ui
      ..siteCheck = b
      ..siteCheckOn = false
      ..change();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || ui.siteCheck != b) return;
      ui
        ..siteCheckOn = true
        ..change();
    });
  }

  /// After a miss: a nudge and "Fix it" (true), or, on the second miss,
  /// the answer shown (false).
  Future<bool> _reflect(
    String nudge,
    String shown,
    SiteCheckLog log, {
    int? tries,
  }) async {
    if ((tries ?? log.tries.length) >= 2) {
      log.outcome = 'shown';
      await ui.ask(shown, const [HelperBtn('OK', BtnKind.yellow)]);
      ui.hideHelper();
      return false;
    }
    await ui.ask(nudge, const [HelperBtn('🔧 Fix it', BtnKind.yellow)]);
    ui.hideHelper();
    return true;
  }

  Future<void> _compareCarts(
    SiteCheckSet e,
    SiteCheckLog log,
    String things,
  ) async {
    final pair = e.options ?? e.givens;
    final i = pair[0], a = pair[1];
    final model = CartsModel([i, a]);
    _showCheck(
      (_) => CartsScene(
        model: model,
        sprites: game.sprites,
        onPick: (v) => ui.pickHook?.call(v),
        things: things,
      ),
    );
    final why = compareWhy(i, a);
    for (;;) {
      final t = await ui.askTiles(
        e.text,
        const ['cart'],
        [i, a],
        last: log.tries.isEmpty ? null : log.tries.last,
      );
      log.tries.add(t);
      ui.closePanel();
      model.choose(t);
      _judged(t == e.answer);
      if (t == e.answer) {
        model.roll(t);
        if (log.tries.length > 1) log.outcome = 'fixed';
        await ui.ask('Yes! $why', const [HelperBtn('Next', BtnKind.yellow)]);
        ui.hideHelper();
        return;
      }
      await wait(350);
      model.choose(null);
      final again = await _reflect(
        compareHint(i, a),
        'Let’s look together. $why',
        log,
      );
      if (!again) {
        model.roll(t == i ? a : i);
        return;
      }
    }
  }

  /// Three carts to put in order: the child taps them smallest first, and
  /// each gets its place (1, 2, 3). Tapped again, it gives it back.
  Future<void> _orderCarts(
    SiteCheckSet e,
    SiteCheckLog log,
    String things,
  ) async {
    final right = e.inOrder!;
    final model = CartsModel(e.options ?? e.givens);
    _showCheck(
      (_) => CartsScene(
        model: model,
        sprites: game.sprites,
        onPick: (v) => ui.pickHook?.call(v),
        things: things,
      ),
    );
    for (;;) {
      final done = Completer<void>();
      ui.showLine(e.text, const ['order'], 'Tap the carts, smallest first.');
      ui.pickHook = (v) {
        if (done.isCompleted) return;
        model.place(v);
        if (model.order.length == right.length) {
          ui.pickHook = null;
          ui.hush();
          done.complete();
        }
      };
      await done.future;
      // a moment to see the last cart take its place
      await wait(450);
      ui.closePanel();
      final got = [...model.order];
      final k = [
        for (var n = 0; n < right.length; n++) n,
      ].where((n) => got[n] != right[n]).firstOrNull;
      log.tries.add(got[k ?? 0]);
      _judged(k == null);
      if (k == null) {
        if (log.tries.length > 1) log.outcome = 'fixed';
        await ui.ask('Yes! ${right.join(', ')}. Smallest to biggest.', const [
          HelperBtn('Next', BtnKind.yellow),
        ]);
        ui.hideHelper();
        return;
      }
      final again = await _reflect(
        'Look at ${got[k]} and ${right[k]}. ${compareHint(got[k], right[k])}',
        'Let’s look together. ${compareWhy(got[k], right[k])} The order is ${right.join(', ')}.',
        log,
      );
      if (!again) {
        model.show(right);
        await wait(900);
        return;
      }
      model.clear();
    }
  }

  /// The pegs in a row, one empty or two: the child sets each empty peg
  /// in turn, first empty peg first.
  Future<void> _nextPeg(SiteCheckSet e, SiteCheckLog log) async {
    final model = PegsModel(e.pegs);
    _showCheck((_) => PegsScene(model: model, sprites: game.sprites));
    final l = e.pegStep;
    final way = l < 0 ? 'down' : 'up';
    final answers = e.pegAnswers;
    for (var k = 0; k < answers.length; k++) {
      final a = answers[k];
      final at = model.next!;
      final before = e.pegs.take(at).whereType<int>().lastOrNull ?? a - l;
      final u = {a, if (k == 0) ...e.errorMap.values};
      for (final v in [a + 1, a - 1, a + l, before]) {
        if (u.length >= 4) break;
        if (v > 0) u.add(v);
      }
      final d = (u.take(4).toList()..sort());
      final tries = log.tries.length;
      for (;;) {
        final t = await ui.askTiles(
          e.text,
          const ['empty peg'],
          d,
          last: log.tries.length > tries ? log.tries.last : null,
        );
        log.tries.add(t);
        ui.closePanel();
        _judged(t == a);
        if (t == a) {
          model.drop(t, good: true);
          if (log.tries.length - tries > 1) log.outcome = 'fixed';
          break;
        }
        model.drop(t, good: false);
        final again = await _reflect(
          e.reflect[e.errorFor(t) ?? ''] ??
              'How much does each peg go $way by?',
          'Each peg goes $way by ${l.abs()}. After $before comes $a.',
          log,
          tries: log.tries.length - tries,
        );
        model.clear();
        if (!again) {
          model.drop(a, good: true);
          await wait(600);
          break;
        }
      }
      if (k + 1 < answers.length) await wait(400);
    }
    await ui.ask(e.pegDoneLine, const [HelperBtn('Next', BtnKind.yellow)]);
    ui.hideHelper();
  }

  /// Planks (or bolts) to sort into boxes of 100, bundles of ten and loose
  /// ones, then: how many is that?
  Future<void> _bundlePlanks(
    SiteCheckSet e,
    SiteCheckLog log,
    String things,
  ) async {
    final p = e.planks;
    final h = p.hundreds, a = p.tens, o = p.ones;
    final i = e.planksTotal;
    final sorted = Completer<void>();
    final model = PlanksModel(h, a, o, () {
      if (!sorted.isCompleted) sorted.complete();
    }, ui.say);
    _showCheck(
      (_) => PlanksScene(model: model, sprites: game.sprites, things: things),
    );
    ui.showLine(e.text, const ['bundles']);
    await sorted.future;
    ui.closePanel();
    await wait(250);
    final whole = e.planksSaid;
    final reversal = h > 0 ? o * 100 + a * 10 + h : o * 10 + a;
    final digits = h + a + o;
    final seen = {i};
    for (final v in [
      reversal,
      digits,
      if (h == 0) a * 100 + o else h * 10 + a,
      i + 10,
      i - 1,
      i + 100,
    ]) {
      if (seen.length >= 4) break;
      if (v > 0 && v != i) seen.add(v);
    }
    final options = seen.toList()..sort();
    model.askTotal();
    final tensAndMore = h > 0
        ? '${placeCount(h, 'hundreds')} is ${h * 100}, and '
              '${placeCount(a, 'tens')} is ${a * 10}'
        : '${placeCount(a, 'tens')} is ${a * 10}';
    for (;;) {
      final v = await ui.askTiles(
        '$whole. How many $things is that?',
        const ['tens', 'ones'],
        options,
        last: log.tries.isEmpty ? null : log.tries.last,
      );
      log.tries.add(v);
      ui.closePanel();
      _judged(v == i);
      if (v == i) {
        model.total(v, done: true);
        if (log.tries.length > 1) log.outcome = 'fixed';
        await ui.ask('$whole make $i. The $things are ready!', const [
          HelperBtn('Next', BtnKind.yellow),
        ]);
        ui.hideHelper();
        return;
      }
      model.total(v, done: false);
      final again = await _reflect(
        v == digits
            ? 'Is each bundle one, or ten?'
            : v == reversal
            ? 'Which number tells the tens? Say the biggest place first.'
            : '$tensAndMore. Then add the ones.',
        '$tensAndMore, and ${placeCount(o, 'ones')} more make $i.',
        log,
      );
      model.total(null, done: false);
      if (!again) {
        model.total(i, done: true);
        await wait(500);
        return;
      }
    }
  }
}
