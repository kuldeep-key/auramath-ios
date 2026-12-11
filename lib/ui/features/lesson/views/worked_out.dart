import 'package:flutter/material.dart';

import '../../../../data/services/sound_effects.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_button.dart';
import '../view_models/lesson_view_model.dart';

/// "How did you work it out?" (QST-06, E7, BT25): the child taps one method
/// name, at most once a session, after a right answer. No wrong answer, and
/// nothing in the lesson changes — it only goes to the parent note.
class WorkedOut extends StatelessWidget {
  const WorkedOut({super.key, required this.vm, this.onPick});

  final LessonViewModel vm;

  /// A method tapped; by default it's only recorded.
  final ValueChanged<String>? onPick;

  /// The method ids and their KEY-DRAFT names (QST-06 §6.3.1).
  static List<(String, String)> methods(AppLocalizations l) => [
    ('counted_on', l.workedOutCountedOn),
    ('counted_back', l.workedOutCountedBack),
    ('used_bond', l.workedOutUsedBond),
    ('made_ten', l.workedOutMadeTen),
    ('tens_and_ones', l.workedOutTensAndOnes),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final given = vm.workedOutMethod;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (id, label)) in methods(l).indexed) ...[
          Pop(
            duration: const Duration(milliseconds: 500),
            delay: Duration(milliseconds: 80 * i),
            child: AuraButton(
              label: label,
              color: given == id
                  ? AuraButtonColor.blue
                  : AuraButtonColor.white,
              onPressed: given != null
                  ? null
                  : () {
                      AuraSound.tap();
                      (onPick ?? vm.workedOut)(id);
                    },
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
