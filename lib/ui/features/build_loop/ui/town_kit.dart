import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../../../data/services/sound_effects.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/farm_valley.dart';
import '../flow/town_ui.dart';

export '../../../core/theme/farm_valley.dart';

/// A number key is never wider than 2 cm (Ashutosh, point 5): about 126
/// logical px at 160 per inch. On a tablet the pad stops growing there.
const padKeyMaxWidth = 126.0;

/// Grandpa Bramble's face in a round well, from Apoorv's art pack (the
/// bramble atlas: bramble-face, and bramble-sleepy at night). He is a bear,
/// never a fox emoji (D-2026-12-24-18).
class BrambleFace extends StatelessWidget {
  const BrambleFace({super.key, this.size = 36, this.sleepy = false});
  final double size;
  final bool sleepy;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Fv.pictureWell,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/town/bramble/${sleepy ? 'sleepy' : 'face'}.png',
        fit: BoxFit.cover,
      ),
    ),
  );
}

// The town's own look: the farm valley UI kit (Figma, handoff document 8).
// Clay-green main buttons with cream words, cream second buttons, butter
// for a pick, every surface on a lip it sinks onto when pressed, Nunito
// heavy throughout. The values live in [Fv].

abstract final class Tk {
  // The old names, now the kit's colours, so every caller follows.
  static const yellow = Fv.leaf; // the main button
  static const yellowLip = Fv.leafLip;
  static const blue = Fv.leaf;
  static const blueLip = Fv.leafLip; // green words
  static const ink = Fv.ink;
  static const muted = Fv.ink2;
  static const line = Fv.creamEdge;
  static const navy = Fv.night;

  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = ink,
    double? height,
    double? spacing,
  }) => TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
    decoration: TextDecoration.none,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
  );
}

/// A surface that sinks onto its lip while pressed: the face moves down by
/// what the lip loses, and the lip shrinks to 1 pt.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.builder,
    this.travel = 4,
    this.semanticLabel,
  });
  final VoidCallback? onTap;
  final Widget Function(BuildContext, bool down) builder;
  final double travel;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    label: widget.semanticLabel,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      // every press is felt, as in the rest of the app
      onTap: widget.onTap == null
          ? null
          : () {
              AuraHaptics.tap();
              widget.onTap!();
            },
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 60),
        offset: Offset.zero,
        child: Transform.translate(
          offset: Offset(0, _down ? widget.travel : 0),
          child: widget.builder(context, _down),
        ),
      ),
    ),
  );
}

/// The look of a button of each kind, at rest and pressed.
({Gradient face, Color pressed, Color lip, Color fg, Color? ring}) _look(
  BtnKind kind,
  bool on,
) => switch (kind) {
  // Main button: green, cream words. Off: cream edge, ink3 words.
  BtnKind.yellow when on => (
    face: Fv.greenFace,
    pressed: Fv.leaf,
    lip: Fv.leafLip,
    fg: Fv.cream,
    ring: null,
  ),
  BtnKind.butter when on => (
    face: Fv.butterFace,
    pressed: Fv.butter,
    lip: Fv.butterLip,
    fg: Fv.ink,
    ring: null,
  ),
  // Second button: cream, ink words; pressed it turns butter-soft.
  BtnKind.white || BtnKind.small when on => (
    face: Fv.cardFace,
    pressed: Fv.butterSoft,
    lip: Fv.creamLipStrong,
    fg: Fv.ink,
    ring: null,
  ),
  BtnKind.grey => (
    face: const LinearGradient(colors: [Fv.creamEdge, Fv.creamEdge]),
    pressed: Fv.creamEdge,
    lip: Fv.creamLipStrong,
    fg: Fv.ink3,
    ring: null,
  ),
  _ => (
    face: const LinearGradient(colors: [Fv.creamEdge, Fv.creamEdge]),
    pressed: Fv.creamEdge,
    lip: Fv.creamLip,
    fg: Fv.ink3,
    ring: null,
  ),
};

/// The kit's buttons: main (green, [BtnKind.yellow]), second (cream,
/// [BtnKind.white] and [BtnKind.small]), butter for a pick, and off
/// ([BtnKind.grey], or any kind without [onTap]). L 64, M 56, S 44.
class TownBtn extends StatelessWidget {
  const TownBtn(
    this.label, {
    super.key,
    required this.onTap,
    this.kind = BtnKind.yellow,
    this.wide = false,
    this.tall = false,
    this.minHeight,
    this.fontSize,
    this.leading,
    this.padding,
    this.child,
  });
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool wide, tall;
  final double? minHeight, fontSize;
  final Widget? leading;
  final EdgeInsets? padding;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final small = kind == BtnKind.small;
    final on = onTap != null;
    final l = _look(kind, on);
    const lipH = 4.0;
    final h = minHeight ?? (small ? 44.0 : (wide || tall ? 64.0 : 56.0));
    return Pressable(
      // the main buttons confirm with the app's soft blip; the second ones
      // are silent (as AuraButton)
      onTap:
          onTap == null || !(kind == BtnKind.yellow || kind == BtnKind.butter)
          ? onTap
          : () {
              AuraSound.tap();
              onTap!();
            },
      travel: lipH - 1,
      semanticLabel: child == null ? null : label,
      builder: (context, down) => Container(
        constraints: BoxConstraints(minHeight: h - lipH),
        width: wide ? double.infinity : null,
        // the lip's room stays the same pressed or not: the press is the
        // Pressable's move, so nothing round the button shifts
        margin: const EdgeInsets.only(bottom: lipH),
        padding: padding ?? EdgeInsets.symmetric(horizontal: small ? 16 : 20),
        decoration: BoxDecoration(
          gradient: down ? null : l.face,
          color: down ? l.pressed : null,
          borderRadius: BorderRadius.circular(Fv.rControl),
          boxShadow: [
            BoxShadow(color: l.lip, offset: Offset(0, down ? 1 : lipH)),
          ],
        ),
        alignment: Alignment.center,
        child:
            child ??
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[
                  IconTheme.merge(
                    data: IconThemeData(color: l.fg, size: 22),
                    child: leading!,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Fv.button.copyWith(
                      fontSize: fontSize ?? (small ? 17 : 20),
                      color: l.fg,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

/// The kit's icon button: a 48 pt cream key on its lip (44 on a card's
/// corner). [green] is the question speaker, the one green control beside
/// a main button; [lit] is a speaker playing (butter).
class TownIconBtn extends StatelessWidget {
  const TownIconBtn({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 48,
    this.close = false,
    this.green = false,
    this.lit = false,
    this.label,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final bool close, green, lit;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final (Gradient face, Color pressed, Color lip, Color fg) = !on
        ? (
            const LinearGradient(colors: [Fv.creamEdge, Fv.creamEdge]),
            Fv.creamEdge,
            Fv.creamLip,
            Fv.ink3,
          )
        : lit
        ? (Fv.butterFace, Fv.butter, Fv.butterLip, Fv.ink)
        : green
        ? (Fv.greenFace, Fv.leaf, Fv.leafLip, Fv.cream)
        : (Fv.cardFace, Fv.butterSoft, Fv.creamLipStrong, Fv.ink);
    final r = size >= 60 ? Fv.rControl : Fv.rKey;
    return Pressable(
      onTap: onTap,
      travel: 3,
      semanticLabel: label,
      builder: (context, down) => Container(
        width: size,
        height: size,
        // the same room pressed or not (the Pressable moves it): a tap
        // never shifts the card round it
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          gradient: down ? null : face,
          color: down ? pressed : null,
          borderRadius: BorderRadius.circular(r),
          boxShadow: [BoxShadow(color: lip, offset: Offset(0, down ? 1 : 4))],
        ),
        alignment: Alignment.center,
        child: IconTheme.merge(
          data: IconThemeData(color: fg, size: size * 0.5),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: fg),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Reads a line aloud.
class SpeakKey extends StatelessWidget {
  const SpeakKey({
    super.key,
    required this.onTap,
    this.size = 48,
    this.green = false,
    this.lit = false,
  });
  final VoidCallback onTap;
  final double size;
  final bool green, lit;

  @override
  Widget build(BuildContext context) => TownIconBtn(
    size: size,
    onTap: onTap,
    green: green,
    lit: lit,
    label: 'Read it to me',
    child: Icon(Icons.volume_up_rounded, size: size * (green ? 0.5 : 0.46)),
  );
}

class CloseKey extends StatelessWidget {
  const CloseKey({super.key, required this.onTap, this.size = 48});
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => TownIconBtn(
    close: true,
    size: size,
    onTap: onTap,
    label: 'Close',
    child: Icon(Icons.close_rounded, size: size * 0.5),
  );
}

/// Back, top left on a full screen.
class BackKey extends StatelessWidget {
  const BackKey({super.key, required this.onTap, this.label = 'Back'});
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) => TownIconBtn(
    onTap: onTap,
    label: label,
    child: const Icon(Icons.chevron_left_rounded, size: 30),
  );
}

/// A card or sheet's face: creamHi to shade, the kit's corner and lip.
class FvCard extends StatelessWidget {
  const FvCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = Fv.rSheet,
    this.sheet = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool sheet;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 4),
    padding: padding,
    decoration: BoxDecoration(
      gradient: sheet ? Fv.sheetFace : Fv.cardFace,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: sheet ? Fv.sheetShadow : Fv.cardShadow,
    ),
    child: child,
  );
}

/// A sheet's big title.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key, this.bottom = 14});
  final String text;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Text(text, style: Fv.title),
  );
}

/// A heading inside a sheet: a card name or row title (Black 18).
class SheetHeading extends StatelessWidget {
  const SheetHeading(this.text, {super.key, this.color = Fv.ink2});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 8),
    child: Text(text, style: Fv.heading.copyWith(color: color)),
  );
}

/// Tells [onChange] its child's size whenever layout gives it a new one,
/// including every step of an animated resize (which no rebuild announces).
class SizeReporter extends SingleChildRenderObjectWidget {
  const SizeReporter({super.key, required this.onChange, super.child});
  final ValueChanged<Size> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onChange);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSizeReporter).onChange = onChange;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onChange);
  ValueChanged<Size> onChange;
  Size? _told;

  @override
  void performLayout() {
    super.performLayout();
    final now = size;
    if (now == _told) return;
    _told = now;
    // after the frame: the listener may want to rebuild
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onChange(now);
    });
  }
}
