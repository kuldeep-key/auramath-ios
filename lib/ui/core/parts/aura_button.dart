import 'package:flutter/material.dart';

import '../../../data/services/sound_effects.dart';
import '../motion/motion.dart';
import '../theme/tokens.dart';

enum AuraButtonColor {
  yellow,
  blue,
  white,

  /// Deleting the family account (`--c:#FF7A59`), grown-ups only: never
  /// on a child's screen (NFR-03).
  coral,
}

/// The one button for every screen, as Figma's Button component (265:25562,
/// size M): a glossy gradient, a glare strip across the top, a dark band
/// inside the bottom edge, a 3 pt navy edge and a 6 pt navy lip that
/// shrinks to 2 pt when pressed. Yellow is the main action in play mode,
/// blue the main action, white the secondary.
class AuraButton extends StatefulWidget {
  const AuraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AuraButtonColor.yellow,
    this.icon,
    this.leading,
    this.iconAbove = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AuraButtonColor color;
  final IconData? icon;

  /// A mark before the label: the Apple logo or Google's "G" on the sign-in
  /// buttons, which their brand rules put on the left.
  final Widget? leading;

  /// Puts [icon] over the label instead of after it: a half-width button on
  /// a phone has no room beside the words, and a child who cannot read
  /// yet still needs the picture (JRN-02).
  final bool iconAbove;

  @override
  State<AuraButton> createState() => _AuraButtonState();
}

/// One colour of the button: gradient, glare, label.
typedef _Look = ({
  Color top,
  Color bottom,
  Color edge,
  double glare,
  Color fg,
  bool labelShadow,
});

class _AuraButtonState extends State<AuraButton> {
  bool _down = false;

  static const _disabled = (
    top: AuraColors.buttonOffTop,
    bottom: AuraColors.buttonOffBottom,
    edge: AuraColors.buttonOffEdge,
    glare: 0.0,
    fg: AuraColors.buttonOffText,
    labelShadow: false,
  );

  _Look get _look => switch (widget.color) {
    AuraButtonColor.yellow => (
      top: AuraColors.yellowTop,
      bottom: AuraColors.yellowBottom,
      edge: AuraColors.navy,
      glare: 0.35,
      fg: AuraColors.buttonYellowText,
      labelShadow: false,
    ),
    AuraButtonColor.blue => (
      top: AuraColors.blueTop,
      bottom: AuraColors.blueLip,
      edge: AuraColors.navy,
      glare: 0.35,
      fg: AuraColors.white,
      labelShadow: true,
    ),
    AuraButtonColor.coral => const (
      top: Color(0xFFFF9579),
      bottom: AuraColors.coral,
      edge: AuraColors.navy,
      glare: 0.4,
      fg: AuraColors.yellowFg,
      labelShadow: false,
    ),
    AuraButtonColor.white => (
      top: AuraColors.white,
      bottom: AuraColors.whiteBottom,
      edge: AuraColors.navy,
      glare: 0.9,
      fg: AuraColors.navy,
      labelShadow: false,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final look = enabled ? _look : _disabled;
    final lip = _down ? 2.0 : 6.0;
    const inner = BorderRadius.all(Radius.circular(AuraRadii.button - 3));
    final shadow = look.labelShadow
        ? const [Shadow(color: AuraColors.navy, offset: Offset(0, 2))]
        : null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                AuraHaptics.tap();
                // the prototype's confirmTap: the main (filled) buttons
                // confirm with a soft blip; white ones are silent
                if (widget.color != AuraButtonColor.white) AuraSound.tap();
                widget.onPressed!();
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          // pressed: sinks onto its lip and shrinks a little, then springs
          // back (the prototype's .btn:active)
          child: AnimatedScale(
            scale: _down && !calmMotion(context) ? 0.97 : 1,
            duration: const Duration(milliseconds: 220),
            curve: AuraCurves.spring,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: EdgeInsets.only(top: 6 - lip),
              constraints: const BoxConstraints(minHeight: 64, minWidth: 140),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AuraRadii.button),
                border: Border.all(color: look.edge, width: 3),
                boxShadow: [
                  BoxShadow(color: look.edge, offset: Offset(0, lip)),
                ],
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [look.top, look.bottom],
                ),
              ),
              child: ClipRRect(
                borderRadius: inner,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // the glare across the top
                    if (look.glare > 0)
                      Positioned(
                        top: 2,
                        left: 5,
                        right: 5,
                        height: 22,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AuraColors.white.withValues(
                              alpha: look.glare,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    // the dark band inside the bottom edge
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 5,
                      child: ColoredBox(color: AuraColors.buttonInnerShade),
                    ),
                    if (widget.iconAbove && widget.icon != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.icon,
                              size: 28,
                              color: look.fg,
                              shadows: shadow,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.label,
                              textAlign: TextAlign.center,
                              style: AuraText.button.copyWith(
                                color: look.fg,
                                shadows: shadow,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 25,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.leading != null) ...[
                              widget.leading!,
                              const SizedBox(width: 12),
                            ],
                            Flexible(
                              child: Text(
                                widget.label,
                                textAlign: TextAlign.center,
                                style: AuraText.button.copyWith(
                                  color: look.fg,
                                  shadows: shadow,
                                ),
                              ),
                            ),
                            if (widget.icon != null) ...[
                              const SizedBox(width: 12),
                              Icon(
                                widget.icon,
                                size: 25.6,
                                color: look.fg,
                                shadows: shadow,
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
