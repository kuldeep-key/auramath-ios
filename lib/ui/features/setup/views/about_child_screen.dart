import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/setup_repository.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/aura_text_field.dart';
import '../../../core/theme/farm_valley.dart';
import '../../../core/theme/tokens.dart';
import 'age_screen.dart';
import 'setup_parts.dart';
import 'year_screen.dart';

/// About your child (the v5 demo's P4): the first name, the age and the
/// grade on one page, so setup is three steps. The grade sets where the
/// maths starts; there is no starting-point or goal question. Consent
/// still comes next, before anything about the child leaves the phone.
class AboutChildScreen extends StatefulWidget {
  const AboutChildScreen({super.key, required this.draft});

  final SetupDraft draft;

  @override
  State<AboutChildScreen> createState() => _AboutChildScreenState();
}

class _AboutChildScreenState extends State<AboutChildScreen> {
  late final _name = TextEditingController(text: widget.draft.name)
    ..addListener(() => setState(() {}));
  late int? _age = widget.draft.age;
  late String? _year = widget.draft.schoolYear ?? _usualFor(_age);

  static String? _usualFor(int? age) =>
      age == null ? null : yearValue((age - 5).clamp(0, setupYears.last));

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _ready =>
      _name.text.trim().isNotEmpty && _age != null && _year != null;

  void _continue() {
    if (!_ready) return;
    widget.draft
      ..name = _name.text.trim()
      ..age = _age
      ..schoolYear = _year
      // the grade sets the start; nothing else is asked
      ..startingPoint = null
      ..canDo = []
      ..goal = null;
    context.push(Paths.setupData);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final usual = _usualFor(_age);
    return AuraPage(
      top: setupTopBar(SetupStep.name),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuraHeading(title: 'About your child'),
          AuraTextField(
            key: const ValueKey('about-name'),
            label: l.setupNameLabel,
            controller: _name,
            capitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.givenName],
            maxLength: 16,
          ),
          const SizedBox(height: 8),
          Text(l.setupNameNote, style: AuraText.caption),
          const SizedBox(height: 20),
          Text('Age', style: AuraText.infoTitle),
          const SizedBox(height: 10),
          AgeChips(
            ages: widget.draft.options?.ages ?? setupAges,
            selected: _age,
            onPick: (age) => setState(() {
              // a new age picks its usual grade, until one is chosen
              if (_year == null || _year == _usualFor(_age)) {
                _year = _usualFor(age);
              }
              _age = age;
            }),
          ),
          const SizedBox(height: 8),
          Text(l.setupAgeRange, style: AuraText.caption),
          const SizedBox(height: 20),
          Text('Grade', style: AuraText.infoTitle),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (:id, :label) in inServerOrder(
                [
                  for (final y in setupYears)
                    (id: yearValue(y), label: yearLabel(l, yearValue(y))),
                ],
                (o) => o.id,
                widget.draft.options?.schoolYears,
                (s) => s,
              ))
                ChoiceChip(
                  key: ValueKey('about-year-$id'),
                  label: Text(
                    id == usual ? '$label · usual' : label,
                    style: AuraText.body.copyWith(
                      color: Fv.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  selected: _year == id,
                  showCheckmark: false,
                  // the kit's pick chips: round, butter when picked
                  shape: const StadiumBorder(),
                  selectedColor: Fv.butter,
                  backgroundColor: Fv.creamHi,
                  side: BorderSide(
                    color: _year == id ? Fv.butterLip : Fv.creamEdge,
                    width: 2,
                  ),
                  onSelected: (_) => setState(() => _year = id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'This sets where the math starts. It moves with your child '
            'as they play, and you can change it in the grown-ups area.',
            style: AuraText.cardLine,
          ),
        ],
      ),
      bottom: AuraButton(
        label: l.setupContinue,
        color: AuraButtonColor.blue,
        onPressed: _ready ? _continue : null,
      ),
    );
  }
}
