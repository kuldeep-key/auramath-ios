import 'package:flutter/material.dart';

import '../../../../data/repositories/family_repository.dart';
import '../../../../data/repositories/town_repository.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/theme/tokens.dart';
import '../../build_loop/data/mayor_note.dart';
import '../../build_loop/data/town_content.dart';
import '../../build_loop/data/town_names.dart';
import 'parts.dart';

/// The Mayor's Note (AUR-224, the v5 demo's weekly note): what the child
/// practised this week in town, in words, behind the grown-ups' passcode.
/// No speed, no comparison, no "n of m" totals.
class MayorNoteScreen extends StatelessWidget {
  const MayorNoteScreen({
    super.key,
    required this.childId,
    required this.family,
    required this.town,
    this.now = DateTime.now,
    this.content = TownContent.load,
    this.curriculumCodes = false,
  });

  /// QST-23 (flag `curriculum_codes`): the skills' Australian Curriculum
  /// codes, folded under the skills, as the demo's Skill map has them.
  final bool curriculumCodes;

  final String childId;
  final FamilyRepository family;
  final TownRepository town;
  final DateTime Function() now;

  /// The catalogue, for the builds' names.
  final Future<TownContent> Function() content;

  static const _status = {
    'Just started': Icons.spa_rounded,
    'Getting steadier': Icons.trending_up_rounded,
    'Still tricky': Icons.extension_rounded,
  };

  @override
  Widget build(
    BuildContext context,
  ) => Loaded<(Child, Map<String, Object?>?, TownContent)>(
    load: () => withChild(family, childId, () async {
      final got = await town.look(childId);
      return (got.state, await content());
    }).then((r) => (r.$1, r.$2.$1, r.$2.$2)),
    fallback: Paths.grownUps,
    builder: (context, data, _) {
      final (child, state, content) = data;
      final townName = townNameOf(state?['town'] as String?) ?? 'their town';
      final note = MayorNote.of(
        state,
        name: child.name,
        town: townName,
        now: now(),
      );
      String buildName(String id) {
        if (id == 'B01') return 'the mayor’s house';
        for (final e in content.catalog) {
          if (e.id == id) return 'the ${e.name.toLowerCase()}';
        }
        return 'a new build';
      }

      return AuraPage(
        top: const AuraTopBar(fallback: Paths.grownUps),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuraHeading(
              title: 'Mayor’s Note',
              subtitle: 'This week in $townName with ${child.name}',
            ),
            if (note == null)
              EmptyNote(
                icon: Icons.holiday_village_rounded,
                title: 'Nothing yet',
                body: 'The note starts once ${child.name} plays in town.',
              )
            else ...[
              GuCard(
                child: Text(
                  note.days == 0
                      ? '${child.name} has not been to town this week.'
                      : '${child.name} played in town on ${note.days} '
                            '${note.days == 1 ? 'day' : 'days'} this week, '
                            'with the math inside the town play.',
                  style: AuraText.body,
                ),
              ),
              if (note.skills.isNotEmpty) ...[
                PartLabel('What ${child.name} practiced'),
                GuCard(
                  child: Column(
                    children: [
                      for (final s in note.skills)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                _status[s.status],
                                color: AuraColors.blueInk,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(s.kind, style: AuraText.infoTitle),
                              ),
                              Text(s.status, style: AuraText.kvValue),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (curriculumCodes && note.skills.isNotEmpty)
                GuCard(
                  child: Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        title: Text(
                          'Curriculum codes',
                          style: AuraText.infoTitle,
                        ),
                        children: [
                          for (final s in note.skills)
                            if (skillCurriculumCodes[s.kind] case final c?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '${s.kind}: ',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TextSpan(text: c),
                                    ],
                                  ),
                                  style: AuraText.body,
                                ),
                              ),
                          Text(curriculumNote, style: AuraText.caption),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              if (note.builtThisWeek.isNotEmpty) ...[
                const PartLabel('New this week'),
                GuCard(
                  child: Text(
                    '${child.name} finished '
                    '${_join([for (final id in note.builtThisWeek) buildName(id)])}.',
                    style: AuraText.body,
                  ),
                ),
              ],
              if (note.effort != null) ...[
                const PartLabel('A moment of effort'),
                GuCard(child: Text(note.effort!, style: AuraText.body)),
              ],
              PartLabel('You might enjoy asking ${child.name}'),
              GuCard(child: Text('“${note.ask}”', style: AuraText.body)),
              const SizedBox(height: 16),
              Text(MayorNote.footer, style: AuraText.caption),
            ],
          ],
        ),
      );
    },
  );

  static String _join(List<String> names) {
    final unique = names.toSet().toList();
    if (unique.length < 2) return unique.join();
    return '${unique.take(unique.length - 1).join(', ')} and ${unique.last}';
  }
}
