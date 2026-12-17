import 'town_content.dart';

/// What a grown-up is told of a child's town without opening it (the
/// Family area): the days they came, and what stands there, by name. Read
/// from the town as it is kept. Nothing here is a count or a score
/// (PAR-03).
class TownGlance {
  const TownGlance({
    this.days = const [],
    this.built = const [],
    this.building = const [],
  });

  /// From a kept town; anything that does not read is left out. Null: a
  /// child who has not been to town.
  static TownGlance? of(Map<String, Object?>? state) {
    if (state == null) return null;
    List<T> list<T>(Object? v) => v is List ? v.whereType<T>().toList() : [];
    final days = {
      for (final v in list<String>(state['visits']))
        if (DateTime.tryParse(v) case final d?)
          DateTime(d.year, d.month, d.day),
    }.toList()..sort();
    final house = state['house'];
    final houseDone = house is Map && house['done'] == true;
    final placed = list<Map<Object?, Object?>>(state['placed']);
    final built = {
      if (houseDone) _house,
      for (final b in list<Map<Object?, Object?>>(state['builds']))
        if (b['id'] case final String id) id,
      for (final p in placed)
        if (p case {'id': final String id, 'done': true}) id,
    };
    final pieces = house is Map ? house['pieces'] : null;
    return TownGlance(
      days: days,
      built: [...built],
      building: [
        if (!built.contains(_house) && pieces is num && pieces > 0) _house,
        for (final p in placed)
          if (p['done'] != true)
            if (p['id'] case final String id) id,
      ],
    );
  }

  static const _house = 'B01';

  /// The days the child came to town, the earliest first.
  final List<DateTime> days;

  /// The ids of the builds finished, and of those begun.
  final List<String> built, building;

  DateTime? get last => days.lastOrNull;

  List<DateTime> since(DateTime from) => [
    for (final d in days)
      if (!d.isBefore(from)) d,
  ];

  /// [ids] by name; a build this app no longer has is left out.
  static List<String> names(TownContent content, List<String> ids) => [
    for (final id in ids)
      if (id == _house)
        'The mayor’s house'
      else
        for (final c in content.catalog)
          if (c.id == id) c.name,
  ];
}
