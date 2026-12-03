import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/tokens.dart';

/// One dot per step of the case (REW-03, audit 1 Dec): the steps done
/// filled, the one the child is on wider, the rest open. Dots only: no
/// number, no "Step 3 of 7", and nothing for a screen reader to count.
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.count, required this.at});

  /// How many steps this case has.
  final int count;

  /// The step the child is on, from 0; [count] once every step is done.
  final int at;

  static const _size = 10.0;

  @override
  Widget build(BuildContext context) {
    final still = calmMotion(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              key: ValueKey('stepDot$i'),
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: i == at ? _size * 2.2 : _size,
              height: _size,
              decoration: BoxDecoration(
                color: i < at
                    ? AuraColors.blue
                    : i == at
                    ? AuraColors.yellow
                    : AuraColors.white,
                borderRadius: BorderRadius.circular(_size),
                border: Border.all(
                  color: i == at ? AuraColors.yellowLip : AuraColors.blue,
                  width: 2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
