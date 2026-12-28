import 'package:flutter/material.dart';

import '../../../../data/services/sound_effects.dart';
import '../../../core/motion/motion.dart';
import '../data/town_jobs.dart';
import '../data/town_spec.dart';
import '../flow/town_ui.dart';
import 'job_pictures.dart';
import 'town_kit.dart';

/// How a job round went, for the flow (coins, the tick) and the report.
typedef JobRoundResult = ({int clean, int fixed, int together, bool left});

/// A job round (the v5 demo's `qr-round`): the townsperson, a picture, the
/// question and a number pad. A first miss gets a way to look again (never
/// "Not quite", and no sound: WRG-01); a second, the worked steps, done
/// together. The end card thanks the mayor, in words only.
class JobRoundSheet extends StatefulWidget {
  const JobRoundSheet({
    super.key,
    required this.job,
    required this.questions,
    required this.say,
    required this.onDone,
    this.basket = false,
    this.onAnswer,
  });

  final TownJob job;

  /// The welcome basket: every answer goes in, none is put right, and
  /// each is told to [onAnswer] with how long it took.
  final bool basket;
  final void Function(bool right, int ms)? onAnswer;
  final List<JobQuestion> questions;
  final void Function(String line) say;
  final void Function(JobRoundResult r) onDone;

  @override
  State<JobRoundSheet> createState() => _JobRoundSheetState();
}

enum _Phase { ask, steps, right, end }

class _JobRoundSheetState extends State<JobRoundSheet> {
  int _i = 0, _misses = 0, _step = 0;
  int _clean = 0, _fixed = 0, _together = 0;
  String _typed = '';
  String? _line;
  _Phase _phase = _Phase.ask;
  final _clock = Stopwatch()..start();

  static const _cheers = [
    'Yay! You got it!',
    'Woo-hoo! That’s it!',
    'Yes! That’s right!',
    'Brilliant! You did it!',
    'Hooray! Just right!',
  ];

  /// The round as served: a chained question becomes its unchained one
  /// when the question before wasn't right first try without help (QST-29).
  late final _qs = [...widget.questions];
  bool _helped = false;

  /// The worked steps were walked for this question: the child types the
  /// answer after them.
  bool _walked = false;

  JobQuestion get _q => _qs[_i];

  /// The worked steps as shown: never the answer (points 7 and 15). The
  /// last step, which says it, is left for the child to type.
  List<String> get _shown {
    final s = trickySteps(_q.steps, _q.answer);
    return s.isNotEmpty
        ? s
        : [_q.steps.first.replaceAll(RegExp('= ${_q.answer}\\b'), '= ?')];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.say(_q.text));
  }

  void _key(String k) {
    if (_phase != _Phase.ask) return;
    AuraHaptics.tap();
    setState(() {
      if (k == '⌫') {
        if (_typed.isNotEmpty) _typed = _typed.substring(0, _typed.length - 1);
      } else if (_typed.length < 5) {
        _typed = _typed == '0' ? k : '$_typed$k';
      }
    });
  }

  void _help() {
    if (_phase != _Phase.ask) return;
    _helped = true;
    if (widget.basket) {
      setState(() => _line = 'Give it a try! Every answer goes in the basket.');
      widget.say(_line!);
      return;
    }
    setState(() => _line = 'Let’s look together. ${_q.hint} Take your time.');
    widget.say(_line!);
  }

  Future<void> _check() async {
    if (_phase != _Phase.ask || _typed.isEmpty) return;
    final v = int.parse(_typed);
    if (widget.basket) {
      // never put right on screen: it all goes in the basket
      final right = _q.isRight(v);
      widget.onAnswer?.call(right, _clock.elapsedMilliseconds);
      AuraHaptics.snap();
      final line = right
          ? 'Into the basket!'
          : 'Into the basket! We’ll practice that kind together.';
      setState(() {
        _phase = _Phase.right;
        _line = line;
      });
      widget.say(line);
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      _nextQuestion();
      return;
    }
    if (_q.isRight(v)) {
      AuraSound.right();
      AuraHaptics.snap();
      final line = _misses == 0
          ? _cheers[(_i + _clean) % _cheers.length]
          : _walked
          ? 'That’s it! We worked it out together.'
          : 'You fixed it yourself!';
      if (_misses == 0) {
        _clean++;
      } else if (_walked) {
        _together++;
      } else {
        _fixed++;
      }
      setState(() {
        _phase = _Phase.right;
        _line = line;
      });
      widget.say(line);
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      _nextQuestion();
      return;
    }
    if (isNearMiss(v, _q.answer)) {
      // the digits swapped: not a miss, so no hint and no steps
      // (D-2026-12-24-06); the number stays to put right
      setState(() => _line = nearMissLine);
      widget.say(nearMissLine);
      return;
    }
    // a miss: quiet, and a way to look again (WRG-01)
    _misses++;
    if (_misses == 1) {
      setState(() {
        _typed = '';
        _line = _q.hint;
      });
      widget.say(_q.hint);
      return;
    }
    setState(() {
      _typed = '';
      _phase = _Phase.steps;
      _step = 0;
      _line = 'Let’s work it out together.';
    });
    widget.say('Let’s work it out together. ${_shown.first}');
  }

  void _nextStep() {
    if (_step < _shown.length - 1) {
      setState(() => _step++);
      widget.say(_shown[_step]);
      return;
    }
    // the last step is the child's: they type the answer
    const line = 'Now you type the answer.';
    setState(() {
      _walked = true;
      _phase = _Phase.ask;
      _typed = '';
      _line = line;
    });
    widget.say(line);
  }

  void _nextQuestion() {
    if (!mounted) return;
    if (_i == widget.questions.length - 1) {
      setState(() {
        _phase = _Phase.end;
        _line = null;
      });
      AuraSound.celebrate();
      AuraHaptics.win();
      widget.say(
        widget.basket
            ? 'Your basket is full! Thank you, Mayor!'
            : 'Thank you, Mayor! ${widget.job.who} is over the moon! '
                  '${_endLine()}',
      );
      return;
    }
    final clean = _misses == 0 && !_helped;
    setState(() {
      _i++;
      final u = _qs[_i].unchained;
      if (!clean && u != null) _qs[_i] = u;
      _helped = false;
      _walked = false;
      _misses = 0;
      _typed = '';
      _line = null;
      _phase = _Phase.ask;
    });
    _clock.reset();
    widget.say(_q.text);
  }

  /// In words, never "N of 3" (PAR-03).
  String _endLine() {
    if (_together == 0 && _fixed == 0) return 'You did them all on your own!';
    if (_together == 0) return 'You spotted a mistake and fixed it yourself!';
    return 'We worked some out together. That’s how mayors learn!';
  }

  Widget _dots() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var k = 0; k < widget.questions.length; k++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 12,
          height: 12,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: k < _i || _phase == _Phase.end
                ? Fv.leaf
                : k == _i
                ? Fv.butter
                : Fv.creamEdge,
          ),
        ),
    ],
  );

  Widget _pad() {
    Widget key(String k, {VoidCallback? onTap, Widget? child, Color? color}) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Pressable(
              key: ValueKey('job-key-$k'),
              onTap: onTap ?? () => _key(k),
              travel: 3,
              semanticLabel: k,
              builder: (context, down) => Container(
                height: 52,
                margin: EdgeInsets.only(
                  top: down ? 3 : 0,
                  bottom: down ? 0 : 3,
                ),
                decoration: BoxDecoration(
                  color: color ?? Fv.creamHi,
                  borderRadius: BorderRadius.circular(Fv.rKey),
                  boxShadow: [
                    BoxShadow(
                      color: Fv.creamLipStrong,
                      offset: Offset(0, down ? 0 : 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: child ?? Text(k, style: Fv.key),
              ),
            ),
          ),
        );
    // each key at most 2 cm (4 px padding each side)
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 3 * (padKeyMaxWidth + 8)),
        child: Column(
          children: [
            for (final row in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
            ])
              Row(children: [for (final k in row) key(k)]),
            Row(
              children: [
                key(
                  'help',
                  onTap: _help,
                  child: Text('✋ Help', style: Fv.label),
                ),
                key('0'),
                key(
                  '⌫',
                  child: const Icon(Icons.backspace_rounded, color: Fv.ink),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    // the next question, and the thank-you card, come in with a fade (the
    // sheet round them resizes smoothly)
    duration: const Duration(milliseconds: 240),
    layoutBuilder: (cur, prev) => Stack(
      alignment: Alignment.topCenter,
      children: [
        for (final p in prev) IgnorePointer(child: ExcludeSemantics(child: p)),
        ?cur,
      ],
    ),
    child: KeyedSubtree(
      key: ValueKey('${_phase == _Phase.end}-$_i'),
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final job = widget.job;
    if (_phase == _Phase.end && widget.basket) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Center(child: Text('🧺', style: TextStyle(fontSize: 64))),
          const SizedBox(height: 8),
          Text(
            'Your basket is full!',
            textAlign: TextAlign.center,
            style: Fv.title,
          ),
          const SizedBox(height: 4),
          Text(
            'Thank you, Mayor!',
            textAlign: TextAlign.center,
            style: Fv.speech,
          ),
          const SizedBox(height: 16),
          TownBtn(
            'Thank you!',
            wide: true,
            onTap: () => widget.onDone((
              clean: _clean,
              fixed: _fixed,
              together: _together,
              left: false,
            )),
          ),
        ],
      );
    }
    if (_phase == _Phase.end) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(child: Text(job.whoPic, style: const TextStyle(fontSize: 64))),
          const SizedBox(height: 8),
          Text(
            'Thank you, Mayor!',
            textAlign: TextAlign.center,
            style: Fv.title,
          ),
          const SizedBox(height: 4),
          Text(
            '${job.who} is over the moon!',
            textAlign: TextAlign.center,
            style: Fv.speech,
          ),
          const SizedBox(height: 10),
          Text(
            _endLine(),
            textAlign: TextAlign.center,
            style: Tk.text(16, weight: FontWeight.w700, color: Tk.muted),
          ),
          if (job.pays) ...[
            const SizedBox(height: 6),
            Text('🪙 New coins!', textAlign: TextAlign.center, style: Fv.label),
          ],
          const SizedBox(height: 16),
          TownBtn(
            'Tick it off ✓',
            wide: true,
            onTap: () => widget.onDone((
              clean: _clean,
              fixed: _fixed,
              together: _together,
              left: false,
            )),
          ),
        ],
      );
    }
    final q = _q;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (!widget.basket) ...[
              TownIconBtn(
                key: const ValueKey('job-back'),
                label: 'Back to town',
                size: 48,
                onTap: () => widget.onDone((
                  clean: _clean,
                  fixed: _fixed,
                  together: _together,
                  left: true,
                )),
                child: const Icon(Icons.chevron_left_rounded, size: 28),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                job.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Fv.heading,
              ),
            ),
            _dots(),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(job.whoPic, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 8),
            Text(job.who, style: Fv.label),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Fv.pictureWell,
            borderRadius: BorderRadius.circular(Fv.rControl),
          ),
          child: q.vis != null
              // QST-31: the demo's picture, drawn from the question's numbers
              ? JobPicture(
                  q.vis!,
                  // the "?" fills in once the answer is in (the demo's)
                  shown: _phase == _Phase.right ? q.answer : null,
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(q.pic, style: const TextStyle(fontSize: 26)),
                ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                q.text,
                key: const ValueKey('job-question'),
                style: Fv.question,
              ),
            ),
            IconButton(
              tooltip: 'Read it to me',
              onPressed: () => widget.say(q.text),
              icon: const Icon(Icons.volume_up_rounded, color: Fv.ink2),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _line == null
              ? const SizedBox(height: 8, key: ValueKey('none'))
              : Padding(
                  key: ValueKey(_line),
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _phase == _Phase.right && !widget.basket
                          ? Fv.leafSoft
                          : Fv.butterSoft,
                      borderRadius: BorderRadius.circular(Fv.rControl),
                    ),
                    child: Text(
                      '🦊 $_line',
                      key: const ValueKey('job-line'),
                      style: Tk.text(17, height: 1.3),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 10),
        if (_phase == _Phase.steps) ...[
          for (var k = 0; k <= _step; k++)
            // each line of the worked example fades in as it comes
            TweenAnimationBuilder<double>(
              key: ValueKey('step-$_i-$k'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 260),
              builder: (_, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 6 * (1 - t)),
                  child: child,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _shown[k],
                  style: Tk.text(18, weight: FontWeight.w800, height: 1.3),
                ),
              ),
            ),
          const SizedBox(height: 8),
          TownBtn(
            _step < _shown.length - 1 ? 'Next' : 'Got it',
            wide: true,
            onTap: _nextStep,
          ),
        ] else ...[
          if (q.choices == null)
            Container(
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Fv.creamHi,
                borderRadius: BorderRadius.circular(Fv.rControl),
                border: Border.all(
                  color: _phase == _Phase.right && !widget.basket
                      ? Fv.leaf
                      : Fv.creamLipStrong,
                  width: 2.5,
                ),
              ),
              child: Text(
                _typed.isEmpty ? '?' : _typed,
                key: const ValueKey('job-typed'),
                style: Fv.answer.copyWith(
                  color: _typed.isEmpty ? Fv.line : Fv.ink,
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (q.choices case final cards?) ...[
            // QST-31: the demo's answer cards, one tap each
            _cards(cards, q),
            const SizedBox(height: 6),
            TownBtn(
              '✋ Help',
              key: const ValueKey('job-help'),
              wide: true,
              kind: BtnKind.white,
              onTap: _phase == _Phase.ask ? _help : null,
            ),
          ] else ...[
            _pad(),
            const SizedBox(height: 6),
            TownBtn(
              // the basket's pad says Done (doc 6, "Welcome basket")
              widget.basket ? 'Done' : '✓ Check',
              key: const ValueKey('job-check'),
              wide: true,
              kind: _typed.isEmpty ? BtnKind.grey : BtnKind.yellow,
              onTap: _typed.isEmpty || _phase != _Phase.ask ? null : _check,
            ),
          ],
        ],
      ],
    );
  }

  Widget _cards(List<int> cards, JobQuestion q) {
    String label(int v) => q.labels?.call(v) ?? '$v';
    // a sentence or a story reads better a card to a line
    final long = cards.any((v) => label(v).length > 12);
    Widget card(int v) => Padding(
      padding: const EdgeInsets.all(4),
      child: Pressable(
        key: ValueKey('job-card-$v'),
        onTap: _phase != _Phase.ask
            ? null
            : () {
                AuraHaptics.tap();
                setState(() => _typed = '$v');
                _check();
              },
        travel: 3,
        semanticLabel: label(v),
        builder: (context, down) => Container(
          height: long ? null : 64,
          constraints: const BoxConstraints(minHeight: 56),
          padding: long
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
              : EdgeInsets.zero,
          margin: EdgeInsets.only(top: down ? 3 : 0, bottom: down ? 0 : 3),
          decoration: BoxDecoration(
            color: _phase == _Phase.right && _typed == '$v'
                ? Fv.leafSoft
                : Fv.creamHi,
            borderRadius: BorderRadius.circular(Fv.rKey),
            boxShadow: [
              BoxShadow(
                color: Fv.creamLipStrong,
                offset: Offset(0, down ? 0 : 3),
              ),
            ],
          ),
          alignment: long ? Alignment.centerLeft : Alignment.center,
          child: long
              ? Text(label(v), style: Tk.text(18, weight: FontWeight.w800))
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label(v), style: Fv.answer),
                ),
        ),
      ),
    );
    return long
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final v in cards) card(v)],
          )
        : Row(children: [for (final v in cards) Expanded(child: card(v))]);
  }
}

/// Today's jobs from the chief of staff (the v5 demo): a clipboard of
/// jobs to do in any order, each with its own tick. No "d of n done": the
/// ticks are enough (PAR-03).
class JobsSheet extends StatelessWidget {
  const JobsSheet({
    super.key,
    required this.jobs,
    required this.done,
    required this.onPick,
    required this.onBack,
    this.morning = false,
    this.arriving,
  });

  final List<TownJob> jobs;
  final Set<String> done;
  final void Function(TownJob job) onPick;
  final VoidCallback onBack;

  /// The first look today: "Good morning, Mayor!".
  final bool morning;

  /// Who moves in tomorrow, for the footer.
  final String? arriving;

  static String title(bool morning, bool allDone) => allDone
      ? 'Every job is done! What a mayor!'
      : morning
      ? 'Good morning, Mayor! Here are today’s jobs.'
      : 'Today’s jobs';

  @override
  Widget build(BuildContext context) {
    final allDone = jobs.every((j) => done.contains(j.id));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text('🦊', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 6),
            Text(
              'From your chief of staff',
              style: Fv.small.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SheetTitle(title(morning, allDone), bottom: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          decoration: BoxDecoration(
            gradient: Fv.woodFace,
            borderRadius: BorderRadius.circular(Fv.rControl),
          ),
          child: Column(
            children: [
              for (final j in jobs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Pressable(
                    key: ValueKey('job-${j.id}'),
                    onTap: done.contains(j.id) ? null : () => onPick(j),
                    travel: 2,
                    semanticLabel:
                        '${j.title}. ${j.place}.${done.contains(j.id) ? ' Done.' : ''}',
                    builder: (context, down) => Container(
                      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: done.contains(j.id) ? Fv.leafSoft : Fv.creamHi,
                        borderRadius: BorderRadius.circular(Fv.rKey),
                      ),
                      child: Row(
                        children: [
                          Text(j.icon, style: const TextStyle(fontSize: 28)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(j.title, style: Tk.text(16, height: 1.2)),
                                Text(
                                  j.place,
                                  style: Tk.text(
                                    14,
                                    weight: FontWeight.w700,
                                    color: Tk.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: done.contains(j.id)
                                  ? Fv.leaf
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Fv.leaf, width: 2.5),
                            ),
                            child: done.contains(j.id)
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 22,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          allDone
              ? 'Build anything you like until the sun goes down.'
              : 'Do them in any order! Tap a job to start.',
          textAlign: TextAlign.center,
          style: Tk.text(15, weight: FontWeight.w700, color: Tk.muted),
        ),
        if (arriving != null) ...[
          const SizedBox(height: 6),
          Text(
            '🚚 More townspeople are coming! $arriving moves in tomorrow.',
            textAlign: TextAlign.center,
            style: Tk.text(15, weight: FontWeight.w700, color: Tk.muted),
          ),
        ],
        const SizedBox(height: 12),
        TownBtn(
          morning ? 'Let’s go!' : 'Back to town',
          wide: true,
          onTap: onBack,
        ),
      ],
    );
  }
}
