import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/family_repository.dart';
import '../../../../data/repositories/grown_up_repository.dart';
import '../../../../data/repositories/town_repository.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/theme/tokens.dart';
import '../../build_loop/data/town_content.dart';
import '../../build_loop/data/town_glance.dart';
import '../../setup/views/year_screen.dart' show yearLabel;
import 'parts.dart';

/// "L4" reads as "4"; a level id of another shape reads as it is.
String levelLabel(String level) =>
    RegExp(r'^L(\d+)$').firstMatch(level)?.group(1) ?? level;

/// One level change in plain words, with no level number (JRN-06, as the
/// prototype's ChildDetail). Going back is for confidence, never a
/// failure.
String levelChangeLine(AppLocalizations l, LevelChange c) => switch (c.reason) {
  'move_up' => l.guLearningMovedUpPlain,
  'down_now' || 'down_next_session' => l.guLearningWentBack,
  _ => l.guLearningChangedPlain,
};

/// ChildDetail (the prototype's, FL-17): tapping a child on the Family
/// area opens this. Their picture (tap to change), how they are doing
/// (what they are working on, from the server's learning memory), their
/// journey (each type's level changes, newest first, in words), and the
/// details to change (ACC-14). No score, count or level number, nothing
/// that judges the child (PAR-03, JRN-06).
///
/// Reads the child again when this phone changes one
/// ([FamilyRepository.childrenChanged]), so a new name shows on return.
class LearningScreen extends StatelessWidget {
  const LearningScreen({
    super.key,
    required this.childId,
    required this.family,
    required this.repo,
    this.town,
    this.content = TownContent.load,
  });

  final String childId;
  final FamilyRepository family;
  final GrownUpRepository repo;

  /// Flag `build_loop` (off by default): the child plays in the town, so
  /// the page says which days they came and what they built, and a row
  /// opens the town to look at. The details have one way in to change
  /// them: the row under them.
  final TownRepository? town;

  /// The builds' names, as the town has them.
  final Future<TownContent> Function() content;

  Future<_Page> _load() async {
    final learning = withChild(family, childId, () => repo.learning(childId));
    final town = this.town;
    if (town == null) return (learning: await learning, town: null);
    final (looking, names) = (town.look(childId), content());
    // first, so a page that can't be read says why as it always has
    final learned = await learning;
    final t = await looking;
    return (
      learning: learned,
      town: (
        read: t.reached || t.state != null,
        glance: TownGlance.of(t.state),
        content: await names,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Loaded<_Page>(
    load: _load,
    refresh: family.childrenChanged,
    fallback: Paths.grownUps,
    builder: (context, data, reload) {
      final (child, types) = data.learning;
      final inTown = data.town;
      final l = AppLocalizations.of(context)!;
      Future<void> edit() async {
        await context.push(Paths.editChild(child.id));
        reload();
      }

      String typeName(LearningType t) =>
          t.id == 'cmp.comparison' ? l.guLearningComparison : l.guLearningOther;
      final year = child.schoolYear;
      return AuraPage(
        top: const AuraTopBar(fallback: Paths.grownUps),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuraHeading(title: child.name),
            Center(
              child: inTown == null
                  ? _EditablePortrait(child: child, onTap: edit)
                  : ChildAvatar(
                      name: child.name,
                      avatar: child.avatar,
                      size: 110,
                    ),
            ),
            PartLabel(l.guChildDoing(child.name), top: 14),
            GuCard(
              child: inTown != null
                  ? _TownCard(name: child.name, town: inTown)
                  : types.isEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.guLearningEmpty, style: AuraText.option),
                        const SizedBox(height: 6),
                        Text(
                          l.guLearningEmptyBody(child.name),
                          style: AuraText.cardLine,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.guChildWorkingOn, style: AuraText.kvLabel),
                        for (final t in types)
                          Text(typeName(t), style: AuraText.kvValue),
                      ],
                    ),
            ),
            if (inTown != null) ...[
              const SizedBox(height: 12),
              NavRow(
                icon: Icons.holiday_village_rounded,
                label: l.guTownLink(child.name),
                detail: l.guTownLinkBody(child.name),
                onTap: () => context.push(Paths.childTown(child.id)),
              ),
              const SizedBox(height: 12),
              NavRow(
                key: const ValueKey('mayor-note-link'),
                icon: Icons.mail_rounded,
                label: 'Mayor’s Note',
                detail: 'What ${child.name} practiced this week, in words',
                onTap: () => context.push(Paths.mayorNote(child.id)),
              ),
            ],
            if (types.isNotEmpty) ...[
              PartLabel(l.guChildJourney(child.name)),
              for (final t in types) ...[
                _TypeCard(name: typeName(t), type: t, now: inTown == null),
                const SizedBox(height: 12),
              ],
            ],
            PartLabel(l.guChildDetails, top: types.isEmpty ? 16 : 4),
            GuCard(
              child: Column(
                children: [
                  KvRow(
                    label: l.guChildFirstName,
                    value: child.name,
                    chevron: inTown == null,
                    onTap: inTown == null ? edit : null,
                  ),
                  KvRow(
                    label: l.guChildAge,
                    value: child.age?.toString() ?? l.guChildNotSet,
                    chevron: inTown == null,
                    onTap: inTown == null ? edit : null,
                  ),
                  KvRow(
                    label: l.guChildYear,
                    value: year == null || yearLabel(l, year).isEmpty
                        ? l.guChildNotSet
                        : yearLabel(l, year),
                    chevron: inTown == null,
                    divider: false,
                    onTap: inTown == null ? edit : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NavRow(
              icon: Icons.edit_rounded,
              label: l.guLearningEdit(child.name),
              detail: inTown == null
                  ? l.guLearningEditBody
                  : l.guLearningEditPictureBody,
              onTap: edit,
            ),
          ],
        ),
      );
    },
  );
}

typedef _InTown = ({bool read, TownGlance? glance, TownContent content});
typedef _Page = ({(Child, List<LearningType>) learning, _InTown? town});

/// The days this week the child came to town, and what they built, by
/// name: no count, no score (PAR-03).
class _TownCard extends StatelessWidget {
  const _TownCard({required this.name, required this.town});

  final String name;
  final _InTown town;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final glance = town.glance;
    if (!town.read) return Text(l.guProgressError, style: AuraText.cardLine);
    if (glance == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.guLearningEmpty, style: AuraText.option),
          const SizedBox(height: 6),
          Text(l.guTownEmptyBody(name), style: AuraText.cardLine),
        ],
      );
    }
    final day = DateFormat.E(Localizations.localeOf(context).toLanguageTag());
    final days = glance.since(weekStart(DateTime.now()));
    final built = TownGlance.names(town.content, glance.built);
    final building = TownGlance.names(town.content, glance.building);
    final rows = [
      (
        l.guTownDays,
        days.isEmpty ? l.guTownNoDays : days.map(day.format).join(', '),
      ),
      if (built.isNotEmpty) (l.guTownBuilt, built.join(', ')),
      if (building.isNotEmpty) (l.guTownBuilding, building.join(', ')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, (label, value)) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          Text(label, style: AuraText.kvLabel),
          const SizedBox(height: 2),
          Text(value, style: AuraText.kvValue),
        ],
      ],
    );
  }
}

/// The child's picture, 110 pt, with a blue pencil badge: tapping changes
/// it (the prototype's `childlook`; here, the details screen's picker).
class _EditablePortrait extends StatelessWidget {
  const _EditablePortrait({required this.child, required this.onTap});

  final Child child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: AppLocalizations.of(context)!.guChildPicture(child.name),
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 110,
        height: 110,
        child: Stack(
          children: [
            ChildAvatar(name: child.name, avatar: child.avatar, size: 110),
            Positioned(
              right: 0,
              bottom: 4,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AuraColors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: AuraColors.white, width: 3),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  size: 18,
                  color: AuraColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A question type and how its level changed, in words.
class _TypeCard extends StatelessWidget {
  const _TypeCard({required this.name, required this.type, this.now = true});

  final String name;
  final LearningType type;

  /// Still practised in lessons; with the town on it is what came before.
  final bool now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return GuCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KvRow(label: name, value: now ? l.guChildNow : null, divider: false),
          if (type.changes.isEmpty)
            Text(l.guLearningNoChanges, style: AuraText.cardLine),
          for (final c in type.changes.reversed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: AuraText.small),
                  Expanded(
                    child: Text(levelChangeLine(l, c), style: AuraText.small),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
