import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../flow/town_ui.dart';

// The town's own look, as the v5 demo's stylesheet has it: chunky rounded
// buttons with a coloured lip that press down, soft white cards, Nunito
// heavy throughout.

abstract final class Tk {
  static const yellow = Color(0xFFFFC531);
  static const yellowLip = Color(0xFFD99A00);
  static const blue = Color(0xFF2F6BFF);
  static const blueLip = Color(0xFF1F4FD6);
  static const ink = Color(0xFF23263A);
  static const muted = Color(0xFF5D6275);
  static const line = Color(0xFFE3E6EE);
  static const navy = Color(0xFF13328F);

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

/// A surface that sinks onto its lip while pressed (the demo's `:active`).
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
    label: widget.semanticLabel,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: Transform.translate(
        offset: Offset(0, _down ? widget.travel : 0),
        child: widget.builder(context, _down),
      ),
    ),
  );
}

/// The demo's `.btn`: yellow, white, small or grey.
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
    final (bg, lip, lipH, fg) = switch (kind) {
      BtnKind.yellow => (Tk.yellow, Tk.yellowLip, 5.0, Tk.ink),
      BtnKind.white => (Colors.white, const Color(0xFFCBD2E1), 5.0, Tk.ink),
      BtnKind.small => (
        const Color(0xFFF2F5FB),
        const Color(0xFFD7DEEC),
        3.0,
        Tk.ink,
      ),
      BtnKind.grey => (
        const Color(0xFFE7EAF1),
        const Color(0xFFCBD2E1),
        5.0,
        Tk.muted,
      ),
    };
    final h = minHeight ?? (small ? 52.0 : (wide || tall ? 72.0 : 64.0));
    return Pressable(
      onTap: onTap,
      travel: lipH - 1,
      builder: (context, down) => Container(
        constraints: BoxConstraints(minHeight: h),
        width: wide ? double.infinity : null,
        margin: EdgeInsets.only(bottom: lipH),
        padding: padding ?? EdgeInsets.symmetric(horizontal: small ? 16 : 22),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: kind == BtnKind.white
              ? Border.all(color: Tk.line, width: 2)
              : null,
          boxShadow: [
            BoxShadow(color: lip, offset: Offset(0, down ? 1 : lipH)),
          ],
        ),
        alignment: Alignment.center,
        child:
            child ??
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 10)],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Tk.text(
                      fontSize ?? (small ? 17 : (tall ? 21 : 20)),
                      color: tall ? Tk.blueLip : fg,
                      height: 1,
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

/// The demo's `.icon-btn`: a small square key (speaker, close).
class TownIconBtn extends StatelessWidget {
  const TownIconBtn({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 52,
    this.close = false,
    this.label,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final bool close;
  final String? label;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    travel: 3,
    semanticLabel: label,
    builder: (context, down) => Container(
      width: size,
      height: size,
      margin: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: close ? const Color(0xFFF2F5FB) : const Color(0xFFEEF3FF),
        borderRadius: BorderRadius.circular(16),
        boxShadow: down
            ? null
            : [
                BoxShadow(
                  color: close
                      ? const Color(0xFFD7DEEC)
                      : const Color(0xFFCBD7F5),
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      alignment: Alignment.center,
      child: child,
    ),
  );
}

/// 🔊 — reads a line aloud.
class SpeakKey extends StatelessWidget {
  const SpeakKey({super.key, required this.onTap, this.size = 52});
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => TownIconBtn(
    size: size,
    onTap: onTap,
    label: 'Read it to me',
    child: Text('🔊', style: TextStyle(fontSize: size > 46 ? 22 : 18)),
  );
}

class CloseKey extends StatelessWidget {
  const CloseKey({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TownIconBtn(
    close: true,
    onTap: onTap,
    label: 'Close',
    child: Text(
      '✕',
      style: Tk.text(20, weight: FontWeight.w900, color: Tk.muted),
    ),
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
    child: Text(text, style: Tk.text(26, weight: FontWeight.w900, height: 1.2)),
  );
}

/// Small caps section heading inside a sheet.
class SheetHeading extends StatelessWidget {
  const SheetHeading(this.text, {super.key, this.color = Tk.blueLip});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 8),
    child: Text(
      text.toUpperCase(),
      style: Tk.text(14, weight: FontWeight.w900, color: color, spacing: 0.7),
    ),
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
