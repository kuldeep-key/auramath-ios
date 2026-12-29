import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../services/api.dart';
import '../services/api_client.dart';
import '../services/key_store.dart';

/// The valley this week (`neighbours` of `GET /api/children/{id}/town`):
/// the neighbour towns' stars so far, and the child's own. The towns are
/// the game's, not other families.
class Valley {
  const Valley({required this.week, required this.stars, required this.towns});

  static Valley? fromJson(Object? j) {
    if (j is! Map) return null;
    final towns = j['towns'];
    if (j['week'] is! String || towns is! List) return null;
    return Valley(
      week: j['week'] as String,
      stars: (j['stars'] as num?)?.toInt() ?? 0,
      towns: [
        for (final t in towns.whereType<Map>())
          if (t['name'] is String && t['stars'] is num)
            (name: t['name'] as String, stars: (t['stars'] as num).toInt()),
      ],
    );
  }

  /// The Monday the week began, YYYY-MM-DD.
  final String week;
  final int stars;
  final List<({String name, int stars})> towns;

  Map<String, Object?> toJson() => {
    'week': week,
    'stars': stars,
    'towns': [
      for (final t in towns) {'name': t.name, 'stars': t.stars},
    ],
  };
}

/// The child's town (flag `build_loop`), kept twice: on the phone, written
/// at once, so it is there with no internet and the moment the app opens;
/// and on the server (`/api/children/{id}/town`), so it is on every family
/// phone and comes back after a reinstall. Opening the town takes
/// whichever copy was saved later. A save that can't reach the server is
/// sent with the next one; it never blocks the child or shows an error.
class TownRepository {
  TownRepository(
    this._client,
    this._store, {
    this.sendAfter = const Duration(seconds: 2),
  });

  final ApiClient _client;
  final KeyStore _store;

  /// A grown-up withdrew consent (ACC-03): the town stops as lessons do.
  /// The server says so when the town is read, and refuses a save (403);
  /// it is false again once the server takes the town.
  final ValueNotifier<bool> paused = ValueNotifier(false);

  /// How long saves are gathered before one is sent to the server.
  final Duration sendAfter;

  static String _key(String childId) => 'town.$childId';
  static String _valleyKey(String childId) => 'town.valley.$childId';
  static String _path(String childId) => '/api/children/$childId/town';

  Timer? _timer;
  String? _unsentChild;
  Map<String, Object?>? _unsent;
  Future<void>? _sending;

  static int _savedAt(Map<String, Object?>? s) =>
      (s?['savedAt'] as num?)?.toInt() ?? 0;

  Future<Map<String, Object?>?> _kept(String childId) async {
    final raw = await _store.read(_key(childId));
    if (raw == null) return null;
    try {
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } on Object {
      return null;
    }
  }

  /// The town as last saved, the later of the phone's copy and the
  /// server's, and the valley this week. Null state: a new town. With no
  /// child chosen ([childId] null) the phone's own copy only.
  Future<({Map<String, Object?>? state, Valley? valley})> load(
    String? childId, {
    Duration wait = const Duration(seconds: 4),
  }) async {
    final id = childId ?? 'local';
    final mine = await _kept(id);
    if (childId == null) return (state: mine, valley: null);
    try {
      final j = (await _client.get(_path(childId)).timeout(wait)) as Map;
      paused.value = j['paused'] == true;
      final valley = Valley.fromJson(j['neighbours']);
      if (valley != null) {
        await _store.write(_valleyKey(id), jsonEncode(valley.toJson()));
      }
      var theirs = (j['state'] as Map?)?.cast<String, Object?>();
      if (theirs != null && _savedAt(theirs) >= _savedAt(mine)) {
        theirs = _withOwnName(theirs, mine);
        await _store.write(_key(id), jsonEncode(theirs));
        return (state: theirs, valley: valley);
      }
      // this phone's copy is the later one (saved with no internet)
      if (mine != null) _queue(childId, mine);
      return (state: mine, valley: valley);
    } on Object catch (e) {
      debugPrint('town not read from the server: $e');
      return (state: mine, valley: await _keptValley(id));
    }
  }

  /// The town to look at only (a grown-up, from the Family area): the
  /// later of the server's copy and this phone's. Nothing is written and
  /// nothing is sent, so looking can never change the child's town.
  /// [reached] false: the server did not answer, so [state] is this
  /// phone's own copy, if it has one.
  Future<({Map<String, Object?>? state, bool reached})> look(
    String childId, {
    Duration wait = const Duration(seconds: 6),
  }) async {
    final mine = await _kept(childId);
    try {
      final j = (await _client.get(_path(childId)).timeout(wait)) as Map;
      final theirs = (j['state'] as Map?)?.cast<String, Object?>();
      return (
        state: _savedAt(theirs) >= _savedAt(mine) ? theirs ?? mine : mine,
        reached: true,
      );
    } on Object catch (e) {
      debugPrint('town not read from the server: $e');
      return (state: mine, reached: false);
    }
  }

  Future<Valley?> _keptValley(String id) async {
    final raw = await _store.read(_valleyKey(id));
    if (raw == null) return null;
    try {
      return Valley.fromJson(jsonDecode(raw));
    } on Object {
      return null;
    }
  }

  /// Keeps [state] on the phone now, and sends it to the server shortly.
  Future<void> save(String? childId, Map<String, Object?> state) async {
    await _store.write(_key(childId ?? 'local'), jsonEncode(state));
    if (childId != null) _queue(childId, state);
  }

  void _queue(String childId, Map<String, Object?> state) {
    _unsentChild = childId;
    _unsent = state;
    _timer?.cancel();
    _timer = Timer(sendAfter, () => unawaited(flush()));
  }

  /// Sends what waits, now (leaving the town, or the timer).
  Future<void> flush() async {
    _timer?.cancel();
    await _sending;
    final childId = _unsentChild, state = _unsent;
    if (childId == null || state == null) return;
    _unsent = null;
    final done = _send(childId, state);
    _sending = done;
    await done;
    if (identical(_sending, done)) _sending = null;
  }

  /// [state] without today's Tricky one (`day.tricky`, `day.trickyOn`) or
  /// a Kindergartner's step past ten (a skill's `pastTen`), for a server
  /// from before them; null if it has none of them. Tried first, so the
  /// skills and the day are not dropped for these.
  static Map<String, Object?>? _withoutNewest(Map<String, Object?> state) {
    const day = {'tricky', 'trickyOn'};
    final d = state['day'], skills = state['skills'];
    final inDay = d is Map && d.keys.any(day.contains);
    final inSkills =
        skills is List &&
        skills.any((s) => s is Map && s.containsKey('pastTen'));
    if (!inDay && !inSkills) return null;
    return _earlier({
      ...state,
      if (inDay)
        'day': {
          for (final e in d.entries)
            if (!day.contains(e.key)) e.key: e.value,
        },
      if (inSkills)
        'skills': [
          for (final s in skills)
            if (s is Map)
              {
                for (final e in s.entries)
                  if (e.key != 'pastTen') e.key: e.value,
              }
            else
              s,
        ],
    });
  }

  /// [state] with no word of how hard the questions are, for a server
  /// from before that was kept; null if it has none to leave out.
  static Map<String, Object?>? _withoutSkills(Map<String, Object?> state) =>
      !state.containsKey('skills')
      ? null
      : _earlier({
          for (final e in state.entries)
            if (e.key != 'skills') e.key: e.value,
        });

  /// [state] with no word of crops, for a server from before they grew;
  /// null if it has none to leave out.
  static Map<String, Object?>? _withoutCrops(Map<String, Object?> state) {
    final placed = state['placed'];
    if (placed is! List || !placed.any((p) => p is Map && p['crop'] != null)) {
      return null;
    }
    return _earlier({
      ...state,
      'placed': [
        for (final p in placed)
          if (p is Map)
            {
              for (final e in p.entries)
                if (e.key != 'crop' && e.key != 'picked') e.key: e.value,
            }
          else
            p,
      ],
    });
  }

  /// [state] with no town name, Level road, roads, cleared ground or build
  /// sizes, for a server from before them; null if it has none to leave
  /// out.
  static Map<String, Object?>? _withoutTown(Map<String, Object?> state) {
    const newer = {'town', 'deeds', 'roads', 'cleared'};
    final placed = state['placed'];
    final sized =
        placed is List && placed.any((p) => p is Map && p.containsKey('size'));
    if (!sized && !state.keys.any(newer.contains)) return null;
    return _earlier({
      for (final e in state.entries)
        if (!newer.contains(e.key))
          e.key: e.key == 'placed' && placed is List
              ? [
                  for (final p in placed)
                    p is Map
                        ? {
                            for (final f in p.entries)
                              if (f.key != 'size') f.key: f.value,
                          }
                        : p,
                ]
              : e.value,
    });
  }

  /// [state] with no word of today's rest or jobs, for a server from
  /// before the day had them; null if it has none to leave out.
  static Map<String, Object?>? _withoutRest(Map<String, Object?> state) {
    const newer = {'rested', 'jobs'};
    final day = state['day'];
    if (day is! Map || !day.keys.any(newer.contains)) return null;
    return _earlier({
      ...state,
      'day': {
        for (final e in day.entries)
          if (!newer.contains(e.key)) e.key: e.value,
      },
    });
  }

  /// A moment earlier than this phone's copy, which has everything and so
  /// must stay the later one when the town is next opened here.
  static Map<String, Object?> _earlier(Map<String, Object?> state) => {
    ...state,
    'savedAt': math.max(0, _savedAt(state) - 1),
  };

  /// A name the child typed for their town stays on this phone: it is
  /// free text, and the town document holds none (PRV-01).
  static Map<String, Object?> _phoneOnly(Map<String, Object?> state) =>
      !state.containsKey('ownName')
      ? state
      : {
          for (final e in state.entries)
            if (e.key != 'ownName') e.key: e.value,
        };

  /// The server's copy, with this phone's typed name kept when the town is
  /// still called by it.
  static Map<String, Object?> _withOwnName(
    Map<String, Object?> theirs,
    Map<String, Object?>? mine,
  ) {
    final own = mine?['ownName'];
    return own is String && theirs['town'] == 'own'
        ? {...theirs, 'ownName': own}
        : theirs;
  }

  Future<void> _send(String childId, Map<String, Object?> sent) async {
    final state = _phoneOnly(sent);
    try {
      final j = await _client.put(_path(childId), {'state': state});
      paused.value = false;
      final valley = Valley.fromJson((j as Map)['neighbours']);
      if (valley != null) {
        await _store.write(_valleyKey(childId), jsonEncode(valley.toJson()));
      }
    } on ApiException catch (e) {
      // An older server refuses the whole town for what it does not know.
      // It is sent again without the newest part, then without the one
      // before, so the rest is still kept there; what was left out stays
      // on this phone, which is the later copy either way.
      final bare = e.status == 400
          ? _withoutNewest(state) ??
                _withoutSkills(state) ??
                _withoutCrops(state) ??
                _withoutTown(state) ??
                _withoutRest(state)
          : null;
      if (bare != null) return _send(childId, bare);
      debugPrint('town not saved to the server: $e');
      // consent withdrawn: nothing more may be kept there (ACC-03)
      if (e.status == 403) paused.value = true;
      // not reached: it goes with the next save. Refused (400): this copy
      // will never be taken, so it is not sent again.
      if (e.offline && _unsent == null) {
        _unsentChild = childId;
        _unsent = state;
      }
    } on Object catch (e) {
      debugPrint('town not saved to the server: $e');
    }
  }

  /// The valley this week, fresh from the server after any waiting save;
  /// with no internet, as last read. Null: never read.
  Future<Valley?> valley(
    String? childId, {
    Duration wait = const Duration(seconds: 4),
  }) async {
    if (childId == null) return null;
    await flush();
    try {
      final j = (await _client.get(_path(childId)).timeout(wait)) as Map;
      paused.value = j['paused'] == true;
      final valley = Valley.fromJson(j['neighbours']);
      if (valley != null) {
        await _store.write(_valleyKey(childId), jsonEncode(valley.toJson()));
        return valley;
      }
    } on Object catch (e) {
      debugPrint('valley not read: $e');
    }
    return _keptValley(childId);
  }
}
