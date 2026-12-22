import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../data/town_names.dart';
import '../flow/town_ui.dart';
import 'town_kit.dart';

/// The child names their town (the v5 demo): three signs to pick from,
/// Shuffle for three more, or type their own. "That's it!" waits for a
/// name; tapped too soon, the signs wiggle and the fox says what to do.
class NameTownSheet extends StatefulWidget {
  const NameTownSheet({
    super.key,
    required this.names,
    required this.onDone,
    required this.say,
    this.random,
  });

  final List<TownName> names;

  /// The picked sign's id and name, or [ownTownId] and the typed name.
  final void Function(String id, String name) onDone;
  final void Function(String line) say;
  final math.Random? random;

  @override
  State<NameTownSheet> createState() => _NameTownSheetState();
}

class _NameTownSheetState extends State<NameTownSheet>
    with SingleTickerProviderStateMixin {
  late final math.Random _random = widget.random ?? math.Random();
  late final List<TownName> _deck = [...widget.names]..shuffle(_random);
  int _at = 0;
  String? _picked; // a sign's id
  bool _typing = false;
  final _own = TextEditingController();
  String? _problem;
  late final _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  List<TownName> get _three => [
    for (var i = 0; i < 3; i++) _deck[(_at + i) % _deck.length],
  ];

  @override
  void dispose() {
    _wiggle.dispose();
    _own.dispose();
    super.dispose();
  }

  void _shuffle() => setState(() {
    _at = (_at + 3) % _deck.length;
    _picked = null;
  });

  void _pick(TownName t) => setState(() {
    _picked = t.id;
    _typing = false;
    _problem = null;
    widget.say(t.name);
  });

  void _nudge(String line) {
    setState(() => _problem = line);
    widget.say(line);
    if (!calmMotion(context)) _wiggle.forward(from: 0);
  }

  void _done() {
    if (_typing) {
      final name = tidyTownName(_own.text);
      final problem = townNameProblem(name);
      if (problem != null) return _nudge(problem);
      return widget.onDone(ownTownId, name);
    }
    final id = _picked;
    if (id == null) return _nudge('Pick a name first! Tap one of the signs.');
    widget.onDone(id, townNameOf(id)!);
  }

  Widget _sign(TownName t) {
    final on = _picked == t.id;
    return Pressable(
      key: ValueKey('town-name-${t.id}'),
      onTap: () => _pick(t),
      travel: 3,
      semanticLabel: t.name,
      builder: (context, down) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: EdgeInsets.only(bottom: down ? 7 : 10, top: down ? 3 : 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: on ? null : Fv.woodFace,
          color: on ? Fv.butterSoft : null,
          borderRadius: BorderRadius.circular(Fv.rKey),
          border: on ? Border.all(color: Fv.butter, width: 3) : null,
          boxShadow: [
            BoxShadow(
              color: on ? Fv.butter : Fv.woodLip,
              offset: Offset(0, down ? 1 : 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Text(t.pic, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(t.name, style: Fv.label.copyWith(fontSize: 20)),
            ),
            if (on) const Icon(Icons.check_rounded, color: Fv.ink, size: 26),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _typing
        ? _own.text.replaceAll(RegExp('[^A-Za-z]'), '').length >= 3
        : _picked != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle('Name your town', bottom: 12),
        AnimatedBuilder(
          animation: _wiggle,
          builder: (context, child) => Transform.translate(
            offset: Offset(
              math.sin(_wiggle.value * math.pi * 6) * 8 * (1 - _wiggle.value),
              0,
            ),
            child: child,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: _typing
                ? Padding(
                    key: const ValueKey('own'),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      key: const ValueKey('town-name-own'),
                      controller: _own,
                      autofocus: true,
                      maxLength: 18,
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                      enableSuggestions: false,
                      style: Fv.label.copyWith(fontSize: 20),
                      onChanged: (_) => setState(() => _problem = null),
                      onSubmitted: (_) => _done(),
                      decoration: InputDecoration(
                        hintText: 'Make up a town name',
                        counterText: '',
                        filled: true,
                        fillColor: Fv.creamHi,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Fv.rControl),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  )
                : Column(
                    key: ValueKey('signs$_at'),
                    children: [for (final t in _three) _sign(t)],
                  ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _problem == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _problem!,
                    style: Fv.small.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
        ),
        Row(
          children: [
            Expanded(
              child: TownBtn(
                _typing ? '🪧 Pick a sign' : '🔀 Shuffle',
                kind: BtnKind.white,
                onTap: _typing
                    ? () => setState(() {
                        _typing = false;
                        _problem = null;
                      })
                    : _shuffle,
              ),
            ),
            if (!_typing) ...[
              const SizedBox(width: 10),
              Expanded(
                child: TownBtn(
                  '✏️ Type my own',
                  kind: BtnKind.white,
                  onTap: () => setState(() {
                    _typing = true;
                    _picked = null;
                    _problem = null;
                  }),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        TownBtn(
          'That’s it!',
          kind: ready ? BtnKind.yellow : BtnKind.grey,
          wide: true,
          onTap: _done,
        ),
      ],
    );
  }
}
