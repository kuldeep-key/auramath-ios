import 'package:flutter/material.dart';

import '../../../../data/repositories/family_repository.dart';
import '../../../../data/services/api.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/aura_text_field.dart';
import '../../setup/views/age_screen.dart' show AgeChips, setupAges;
import '../../setup/views/year_screen.dart' show yearIdFrom;
import '../../setup/views/setup_parts.dart' show ConsentCheck;
import '../../../core/theme/tokens.dart';
import 'parts.dart';

/// AddChild (667:87): a first name, their age (as setup asks it, so
/// Grown-ups never shows "Age: Not set" for a child added here), and the
/// school year if the grown-up wants (typed, sent as its id). "I agree" records the
/// grown-up's consent first if this account has none yet.
class AddChildScreen extends StatefulWidget {
  const AddChildScreen({super.key, required this.family});

  final FamilyRepository family;

  @override
  State<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends State<AddChildScreen> {
  final _name = TextEditingController();
  final _year = TextEditingController();
  int? _age;
  bool _busy = false;

  /// The prototype's tick: "I am this child's parent or guardian".
  bool _agreed = false;
  String? _nameError;
  String? _ageError;
  String? _yearError;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _name.text.trim();
    final typed = _year.text.trim();
    final year = typed.isEmpty ? null : yearIdFrom(typed);
    final l = AppLocalizations.of(context)!;
    final badYear = typed.isNotEmpty && year == null;
    if (name.isEmpty || _age == null || badYear) {
      setState(() {
        _nameError = name.isEmpty ? l.guAddChildNameNeeded : null;
        _ageError = _age == null ? l.guAddChildAgeNeeded : null;
        _yearError = badYear ? l.guAddChildYearUnknown : null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _nameError = _ageError = _yearError = null;
      _error = null;
    });
    try {
      await widget.family.giveConsent();
      await widget.family.addChild({
        'displayName': name,
        'age': _age,
        'schoolYear': ?year,
      });
      if (mounted) popOr(context, Paths.grownUps);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AuraPage(
      top: const AuraTopBar(fallback: Paths.grownUps),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuraHeading(title: l.guAddChildTitle, subtitle: l.guAddChildBody),
          AuraTextField(
            label: l.guAddChildName,
            controller: _name,
            capitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            error: _nameError,
          ),
          SectionLabel(l.guAddChildAge),
          AgeChips(
            ages: setupAges,
            selected: _age,
            onPick: (age) => setState(() {
              _age = age;
              _ageError = null;
            }),
          ),
          if (_ageError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _ageError!,
                // as a text field's own error reads
                style: AuraText.small.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          const SizedBox(height: 16),
          AuraTextField(
            label: l.guAddChildYear,
            hint: l.guAddChildYearHint,
            controller: _year,
            error: _yearError,
            capitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _add(),
          ),
          const SizedBox(height: 14),
          ConsentCheck(
            value: _agreed,
            label: l.guAddChildConsent,
            onChanged: (v) => setState(() => _agreed = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            ErrorNote(_error!),
          ],
        ],
      ),
      bottom: AuraButton(
        label: l.guAddChildAgree,
        color: AuraButtonColor.blue,
        onPressed: _busy || !_agreed ? null : _add,
      ),
    );
  }
}
