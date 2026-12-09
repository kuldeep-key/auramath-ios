import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/setup_repository.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/choice_tile.dart';
import 'setup_parts.dart';

/// School grades, Kindergarten to 5th grade: the usual grade for ages 5
/// to 10 (grade = age − 5). Sent as the ids of `/api/setup/options`; the
/// ids keep their old names (`year_2`), so nothing stored changes.
const setupYears = [0, 1, 2, 3, 4, 5];

String yearValue(int year) => year == 0 ? 'kindergarten' : 'year_$year';

/// The grade's label ("2nd grade"). A value that isn't one of the ids (a
/// child added before the ids, saved as "Year 2") is read with
/// [yearIdFrom]; one that doesn't parse shows no grade (empty).
String yearLabel(AppLocalizations l, String value) {
  final id = value == 'kindergarten' || value.startsWith('year_')
      ? value
      : yearIdFrom(value);
  if (id == null) return '';
  if (id == 'kindergarten') return l.setupKindergarten;
  return switch (id) {
    'year_1' => l.setupGrade1,
    'year_2' => l.setupGrade2,
    'year_3' => l.setupGrade3,
    'year_4' => l.setupGrade4,
    'year_5' => l.setupGrade5,
    _ => '',
  };
}

const _ordinals = {
  'first': 1,
  'second': 2,
  'third': 3,
  'fourth': 4,
  'fifth': 5,
};

/// The grade id for what a grown-up typed, or null when it isn't
/// Kindergarten to 5th grade. US forms ("2", "2nd", "2nd grade",
/// "grade 2", "gr 2", "second grade", "K", "kindergarten") and the old
/// ones ("Year 2", "Yr 2", "Kindy").
String? yearIdFrom(String typed) {
  var t = typed.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (t.isEmpty) return null;
  if (t == 'k' || t.startsWith('kind')) return 'kindergarten';
  t = t
      .replaceFirst(RegExp(r'^(year|yr|grade|gr)\.?\s*'), '')
      .replaceFirst(RegExp(r'\s*grade$'), '')
      .trim();
  final n =
      _ordinals[t] ??
      int.tryParse(t.replaceFirst(RegExp(r'(st|nd|rd|th)$'), ''));
  return n != null && n > 0 && setupYears.contains(n) ? yearValue(n) : null;
}

/// Year (643:66). The usual year for the child's age is flagged and
/// chosen to start with.
class YearScreen extends StatefulWidget {
  const YearScreen({super.key, required this.draft});

  final SetupDraft draft;

  @override
  State<YearScreen> createState() => _YearScreenState();
}

class _YearScreenState extends State<YearScreen> {
  /// The age when this screen opened. Setup clears the draft once the
  /// child is saved, while this screen can still be under the next ones
  /// and rebuild, so it is never read from the draft again.
  late final int? _age = widget.draft.age;
  late final int? _usual = _age == null
      ? null
      : (_age - 5).clamp(0, setupYears.last);
  late String? _year =
      widget.draft.schoolYear ?? (_usual == null ? null : yearValue(_usual));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AuraPage(
      top: setupTopBar(SetupStep.year),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuraHeading(
            title: sentence(
              l.setupYearTitle(childName(context, widget.draft.name)),
            ),
          ),
          for (final (:id, :label) in inServerOrder(
            [
              for (final y in setupYears)
                (id: yearValue(y), label: yearLabel(l, yearValue(y))),
            ],
            (o) => o.id,
            widget.draft.options?.schoolYears,
            (s) => s,
          )) ...[
            ChoiceTile(
              label: label,
              flag: _usual != null && id == yearValue(_usual)
                  ? l.setupYearUsual(_age!)
                  : null,
              selected: _year == id,
              onTap: () => setState(() => _year = id),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
      bottom: AuraButton(
        label: l.setupContinue,
        color: AuraButtonColor.blue,
        onPressed: _year == null
            ? null
            : () {
                widget.draft.schoolYear = _year;
                context.push(Paths.setupStart);
              },
      ),
    );
  }
}
