// The Mayor's Note (the v5 demo's weekly note for grown-ups), worked out
// from the town as it is kept. In words: no speed, no comparison with
// other children, and no "n of m" totals (D-2026-12-07-02, J7 6.11).

/// What a kind of question is called for a grown-up.
const _kindNames = {
  'add': 'Adding',
  'take': 'Taking away',
  'two-step': 'Two-step problems',
  'compare': 'Comparing',
};

typedef NoteSkill = ({String kind, String status});

/// QST-23: where each kind sits in the Australian Curriculum v9, from the
/// farm valley demo's skill table (Find the total, Find a missing part and
/// Compare share their codes; Two-step problems is the demo's own line).
const skillCurriculumCodes = {
  'Adding': 'Y1 AC9M1N08 · Y2 AC9M2N06',
  'Taking away': 'Y1 AC9M1N08 · Y2 AC9M2N06',
  'Comparing': 'Y1 AC9M1N08 · Y2 AC9M2N06',
  'Two-step problems': 'Year 3 and up (code not verified)',
};

const curriculumNote =
    'Skill names are Auramath’s own. The codes show where each skill sits '
    'in the Australian Curriculum v9.';

class MayorNote {
  const MayorNote({
    required this.days,
    required this.skills,
    required this.builtThisWeek,
    required this.effort,
    required this.ask,
  });

  /// How many days the child came to town in the last seven, for the
  /// grown-up (the child is never shown this).
  final int days;

  /// Each kind of question met: Just started, Getting steadier or Still
  /// tricky.
  final List<NoteSkill> skills;

  /// The ids of the builds finished in the last seven days.
  final List<String> builtThisWeek;

  /// One moment of effort, or null when there is none to tell.
  final String? effort;

  /// A question the grown-up might enjoy asking.
  final String ask;

  static const footer =
      'Progress is worked out automatically from play. Your child never '
      'sees these words or numbers.';

  /// From a kept town [state]; null for a child who has not been to town.
  static MayorNote? of(
    Map<String, Object?>? state, {
    required String name,
    required String town,
    required DateTime now,
  }) {
    if (state == null) return null;
    List<T> list<T>(Object? v) => v is List ? v.whereType<T>().toList() : [];
    final from = DateTime(now.year, now.month, now.day - 6);
    final days = {
      for (final v in list<String>(state['visits']))
        if (DateTime.tryParse(v) case final d? when !d.isBefore(from))
          DateTime(d.year, d.month, d.day),
    }.length;

    final skills = <NoteSkill>[];
    for (final s in list<Map<Object?, Object?>>(state['skills'])) {
      final kind = _kindNames[s['id']];
      if (kind == null) continue;
      final recent = list<Map<Object?, Object?>>(s['recent']);
      final clean = recent.where((r) => r['clean'] == true).length;
      final taught = s['taught'] is num && (s['taught']! as num) > 0;
      final status = s['ease'] == true || (taught && clean * 2 < recent.length)
          ? 'Still tricky'
          : recent.length < 3
          ? 'Just started'
          : clean * 2 >= recent.length
          ? 'Getting steadier'
          : 'Still tricky';
      skills.add((kind: kind, status: status));
    }

    final weekMs = from.millisecondsSinceEpoch;
    final built = [
      for (final b in list<Map<Object?, Object?>>(state['builds']))
        if (b case {
          'id': final String id,
          'at': final num at,
        } when at >= weekMs)
          id,
    ];

    final log = list<Map<Object?, Object?>>(state['log']);
    final effort = log.any((l) => l['outcome'] == 'fixed')
        ? '$name spotted a mistake and fixed it on their own.'
        : log.any((l) => l['outcome'] == 'shown' || l['outcome'] == 'taught')
        ? '$name kept going on a tricky one and worked it out step by step.'
        : null;

    return MayorNote(
      days: days,
      skills: skills,
      builtThisWeek: built,
      effort: effort,
      ask: built.isNotEmpty
          ? 'What did you build in $town this week, and how did you work '
                'it out?'
          : 'What would you like to build next in $town?',
    );
  }
}
