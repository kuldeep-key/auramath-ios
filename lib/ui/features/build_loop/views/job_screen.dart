import 'package:flutter/material.dart';

import '../../../core/board/bar.dart';
import '../../../core/board/block_bar.dart';
import '../../../core/motion/confetti.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../child_home/views/play_icon_button.dart';
import '../../../core/parts/ribbon.dart';
import '../../../core/parts/speak_button.dart';
import '../../../core/theme/tokens.dart';
import '../build_loop_content.dart';

// DEV SLICE (flag `build_loop`) — playing one job. Reuses the drawing
// primitives (Bar, BlockBar) and the aura widgets; the problem comes from
// local content. A right answer builds the piece at the answer's size,
// says "it fits!", then returns to the town with the job built.
class JobScreen extends StatefulWidget {
  const JobScreen({
    super.key,
    required this.job,
    required this.cards,
    required this.onBuilt,
    required this.onLeave,
  });

  final BuildJob job;

  /// The answer cards in display order (answer + distractors, shuffled).
  final List<int> cards;

  /// Called once the piece is built (the right card).
  final VoidCallback onBuilt;
  final VoidCallback onLeave;

  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  bool _built = false;
  bool _hint = false;
  final _wrong = <int>{};

  BuildJob get job => widget.job;

  void _choose(int value) {
    if (value == job.answer) {
      setState(() => _built = true);
      widget.onBuilt();
    } else {
      setState(() => _wrong.add(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = job.unit.isEmpty ? '${job.answer}' : '${job.answer} ${job.unit}';
    return AuraPage(
      play: true,
      top: Align(
        alignment: Alignment.centerLeft,
        child: PlayIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back to the town',
          onPressed: widget.onLeave,
        ),
      ),
      body: _built
          ? _BuiltPiece(job: job, label: label)
          : _Question(job: job, hint: _hint),
      bottom: _built
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Ribbon(text: job.built),
                const SizedBox(height: 12),
                AuraButton(
                  key: const Key('backToTown'),
                  label: 'Back to the town',
                  onPressed: widget.onLeave,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final v in widget.cards) ...[
                  AuraButton(
                    key: Key('card-$v'),
                    label: job.unit.isEmpty ? '$v' : '$v ${job.unit}',
                    color: _wrong.contains(v)
                        ? AuraButtonColor.white
                        : AuraButtonColor.white,
                    onPressed: _wrong.contains(v) ? null : () => _choose(v),
                  ),
                  const SizedBox(height: 10),
                ],
                AuraButton(
                  key: const Key('helpMe'),
                  label: 'Help me',
                  color: AuraButtonColor.blue,
                  leading: const Icon(Icons.support_rounded, size: 22),
                  onPressed: () => setState(() => _hint = true),
                ),
              ],
            ),
    );
  }
}

/// The question strip: the structure chip, the problem with its keyword
/// highlighted and read aloud, and the hint once asked.
class _Question extends StatelessWidget {
  const _Question({required this.job, required this.hint});

  final BuildJob job;
  final bool hint;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Chip(job.kind),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _keyworded(job)),
          SpeakButton(text: job.question),
        ],
      ),
      if (hint) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AuraColors.blueTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AuraColors.blue, width: 2),
          ),
          child: Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded),
              const SizedBox(width: 8),
              Expanded(
                child: Text(job.hint, style: AuraText.play.copyWith(fontSize: 16)),
              ),
            ],
          ),
        ),
      ],
    ],
  );

  /// The problem with [job.keyword] in bold, so "shorter"/"altogether"
  /// stand out (what a careless reader slips on).
  Widget _keyworded(BuildJob job) {
    final base = AuraText.play.copyWith(fontSize: 22, color: AuraColors.white);
    final parts = job.question.split(job.keyword);
    final spans = <TextSpan>[];
    for (var i = 0; i < parts.length; i++) {
      spans.add(TextSpan(text: parts[i]));
      if (i < parts.length - 1) {
        spans.add(
          TextSpan(
            text: job.keyword,
            style: base.copyWith(
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
            ),
          ),
        );
      }
    }
    return Text.rich(TextSpan(style: base, children: spans));
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AuraColors.white,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: AuraText.play.copyWith(fontSize: 13, color: AuraColors.blue),
    ),
  );
}

/// The built piece, drawn to the answer's size with the drawing engine:
/// a plain bar for lengths, place-value blocks for counts.
class _BuiltPiece extends StatelessWidget {
  const _BuiltPiece({required this.job, required this.label});

  final BuildJob job;
  final String label;

  @override
  Widget build(BuildContext context) {
    final piece = switch (job.pieceShape) {
      PieceShape.bar => SizedBox(
        // the bar's length derives from the answer (clamped to the screen)
        width: (job.answer * 28.0).clamp(40, 320),
        height: 48,
        child: Bar(
          color: job.pieceColor,
          child: Text(
            label,
            style: AuraText.play.copyWith(
              color: AuraColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      PieceShape.blocks => BlockBar(value: job.answer, color: job.pieceColor),
    };
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Pop(
                duration: const Duration(milliseconds: 500),
                child: piece,
              ),
              const SizedBox(height: 16),
              Text(
                label,
                key: const Key('builtLabel'),
                style: AuraText.cheer.copyWith(fontSize: 26),
              ),
            ],
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(
            child: Confetti(count: 80, delay: Duration(milliseconds: 150)),
          ),
        ),
      ],
    );
  }
}
