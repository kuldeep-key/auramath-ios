import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../../../core/parts/speak_button.dart' show ReadAloud;
import '../../child_home/views/journey_screens.dart' show Choice;
import '../flow/town_ui.dart' show BtnKind;
import 'town_kit.dart';

/// The mayor's look, picked in the town (the farm valley kit's
/// "mayor-picker"): Grandpa Bramble asks on a speech card, the look picked
/// shows big in the middle, and the eight looks sit four to a row on a
/// sheet below with "This is me!" and "Surprise me" under them. The same
/// eight looks and keys as the app's other pickers (ACC-12, AVT-01: never
/// labelled or sorted by gender).
class FarmLookPicker extends StatefulWidget {
  const FarmLookPicker({
    super.key,
    required this.prompt,
    required this.choices,
    required this.onChoose,
    this.current,
    this.onBack,
    this.chooseLabel = 'This is me!',
    this.surpriseLabel = 'Surprise me',
    this.failedText,
    this.random,
  });

  final String prompt;
  final List<Choice> choices;
  final String? current;

  /// Saves the pick; throws when it cannot be saved.
  final Future<void> Function(String id) onChoose;

  /// Back to the town; none in first run, where the step is answered first.
  final VoidCallback? onBack;
  final String chooseLabel, surpriseLabel;
  final String Function(Exception)? failedText;
  final Random? random;

  @override
  State<FarmLookPicker> createState() => _FarmLookPickerState();
}

class _FarmLookPickerState extends State<FarmLookPicker> {
  late String? _picked = widget.current;
  bool _saving = false;
  String? _failed;
  late final _random = widget.random ?? Random();

  void _pick(String id) => setState(() {
    _picked = id;
    _failed = null;
  });

  Future<void> _choose() async {
    final id = _picked;
    if (id == null) return;
    setState(() => _saving = true);
    try {
      await widget.onChoose(id);
    } on Exception catch (e) {
      if (mounted) {
        setState(
          () => _failed = widget.failedText?.call(e) ?? 'That didn’t save.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _speechCard(ReadAloud? voice) => FvCard(
    padding: const EdgeInsets.fromLTRB(14, 10, 10, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Fv.pictureWell,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const ExcludeSemantics(
                child: Text('🦊', style: TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Grandpa Bramble',
                style: Fv.small.copyWith(color: Fv.leaf),
              ),
            ),
            if (voice != null)
              SpeakKey(onTap: () => voice.say(widget.prompt), size: 48),
          ],
        ),
        const SizedBox(height: 6),
        Text(widget.prompt, style: Fv.speech),
      ],
    ),
  );

  Widget _preview() {
    final picked = [
      for (final c in widget.choices)
        if (c.id == _picked) c,
    ].firstOrNull;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            key: const Key('look-preview'),
            decoration: BoxDecoration(
              color: Fv.pictureWell,
              borderRadius: BorderRadius.circular(Fv.rCard),
            ),
            padding: const EdgeInsets.all(14),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, a) => ScaleTransition(
                scale: Tween(begin: 0.9, end: 1.0).animate(a),
                child: FadeTransition(opacity: a, child: child),
              ),
              child: picked == null
                  ? const FittedBox(
                      key: ValueKey('none'),
                      child: Text('🙂', style: TextStyle(fontSize: 72)),
                    )
                  : FittedBox(key: ValueKey(picked.id), child: picked.art),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid() => Column(
    spacing: 12,
    children: [
      for (var r = 0; r < widget.choices.length; r += 4)
        Row(
          spacing: 12,
          children: [
            for (var k = r; k < r + 4; k++)
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: k >= widget.choices.length
                      ? const SizedBox()
                      : Pop(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.ease,
                          delay: Duration(milliseconds: k * 50),
                          child: _LookTile(
                            key: Key('choice-${widget.choices[k].id}'),
                            choice: widget.choices[k],
                            picked: widget.choices[k].id == _picked,
                            onTap: () => _pick(widget.choices[k].id),
                          ),
                        ),
                ),
              ),
          ],
        ),
    ],
  );

  Widget _sheet(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      16,
      18,
      16,
      16 + MediaQuery.paddingOf(context).bottom,
    ),
    decoration: const BoxDecoration(
      gradient: Fv.cardFace,
      borderRadius: BorderRadius.vertical(top: Radius.circular(Fv.rSheet)),
      boxShadow: Fv.sheetShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Padding(padding: const EdgeInsets.all(4), child: _grid()),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _failed == null
              ? const SizedBox(width: double.infinity)
              : Text(
                  _failed!,
                  textAlign: TextAlign.center,
                  style: Fv.body.copyWith(color: Fv.danger),
                ),
        ),
        TownBtn(
          widget.chooseLabel,
          key: const Key('choose'),
          wide: true,
          onTap: _picked == null || _saving ? null : _choose,
        ),
        TownBtn(
          widget.surpriseLabel,
          key: const Key('surprise'),
          kind: BtnKind.white,
          onTap: widget.choices.isEmpty
              ? null
              : () => _pick(
                  widget.choices[_random.nextInt(widget.choices.length)].id,
                ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final voice = ReadAloud.maybeOf(context);
    return Scaffold(
      backgroundColor: Fv.cream,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: Fv.sheetFace),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    if (widget.onBack case final back?)
                      BackKey(key: const Key('look-back'), onTap: back),
                    _speechCard(voice),
                  ],
                ),
              ),
              // the look picked, big, in the room that is left
              Expanded(child: _preview()),
              _sheet(context),
            ],
          ),
        ),
      ),
    );
  }
}

/// A look on the sheet: a green picture well; picked, a butter ring and a
/// tick on its corner (the kit's picked tile).
class _LookTile extends StatelessWidget {
  const _LookTile({
    super.key,
    required this.choice,
    required this.picked,
    required this.onTap,
  });

  final Choice choice;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: picked,
    label: choice.label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: picked ? 1.05 : 1,
        duration: const Duration(milliseconds: 200),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: picked ? Fv.butterSoft : Fv.pictureWell,
                  borderRadius: BorderRadius.circular(Fv.rKey),
                  border: Border.all(
                    color: picked ? Fv.butterLip : Fv.creamEdge,
                    width: picked ? 3 : 2,
                  ),
                ),
                child: FittedBox(child: choice.art),
              ),
            ),
            Positioned(
              top: -6,
              right: -6,
              child: AnimatedScale(
                scale: picked ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Fv.leaf,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
