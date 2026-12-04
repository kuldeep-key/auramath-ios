import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/ribbon.dart';
import '../../../core/parts/step_dots.dart';
import '../../../core/theme/tokens.dart';

/// The first meeting (AI-07): with the grown-up there, the case partner
/// says it is a computer helper, an AI, that Julia's team wrote its rules,
/// that it can make mistakes, and that the grown-up can see the work.
/// The lines come in up to three short pages, one idea each (audit 1 Dec),
/// with step dots, Next, and Let's start on the last.
// Draft: no Figma frame yet; built from the child's play screens.
class MeetPartnerScreen extends StatefulWidget {
  const MeetPartnerScreen({
    super.key,
    required this.served,
    required this.onSay,
    required this.onStart,
    this.readAloud = true,
    this.figure,
  });

  /// The child's tutor (TTR-01); the detective portrait without one.
  final Widget? figure;

  /// The lines the content serves; empty: the bundled drafts.
  final List<String> served;

  /// Reads a line aloud in the case partner's voice: [tapped] when the
  /// child asked ("Hear it again"), else as the screen opens.
  final void Function(String text, {required bool tapped}) onSay;

  /// "Let's start": the scene is done for this child.
  final VoidCallback onStart;

  /// Spoken as it opens, too.
  final bool readAloud;

  @override
  State<MeetPartnerScreen> createState() => _MeetPartnerScreenState();
}

/// [lines] in up to three pages, the first pages taking one more line
/// each when they don't share out evenly: four lines go 2, 1, 1.
List<List<String>> meetPages(List<String> lines) {
  if (lines.isEmpty) return const [];
  final n = lines.length < 3 ? lines.length : 3;
  final base = lines.length ~/ n;
  final extra = lines.length % n;
  final pages = <List<String>>[];
  var at = 0;
  for (var i = 0; i < n; i++) {
    final size = base + (i < extra ? 1 : 0);
    pages.add(lines.sublist(at, at + size));
    at += size;
  }
  return pages;
}

class _MeetPartnerScreenState extends State<MeetPartnerScreen> {
  List<String> _lines = const [];
  bool _said = false;
  int _page = 0;

  List<List<String>> get _pages => meetPages(_lines);
  String get _shown => _pages.isEmpty ? '' : _pages[_page].join(' ');
  bool get _last => _page >= _pages.length - 1;

  void _next() {
    setState(() => _page++);
    if (widget.readAloud) widget.onSay(_shown, tapped: false);
  }

  /// Runs again whenever something the screen reads changes (the voice,
  /// the text size): the lines are read each time, and said only once.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l = AppLocalizations.of(context)!;
    _lines = widget.served.isNotEmpty
        ? widget.served
        : [l.kidMeetLine1, l.kidMeetLine2, l.kidMeetLine3, l.kidMeetLine4];
    if (_page >= _pages.length) _page = 0;
    if (widget.readAloud && !_said) {
      _said = true;
      widget.onSay(_shown, tapped: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AuraPage(
      play: true,
      // the prototype's Meet: a white pill saying the family is here, the
      // tutor talking, the ribbon, and this page's lines
      top: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Center(
          child: Container(
            key: const Key('grownUpNote'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AuraColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const Icon(
                  Icons.family_restroom_rounded,
                  size: 18,
                  color: AuraColors.navy,
                ),
                Flexible(
                  child: Text(
                    l.kidMeetGrownUp,
                    style: AuraText.small.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AuraColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 16,
        children: [
          widget.figure ?? const Float(child: Portrait(size: 120)),
          Semantics(header: true, child: Ribbon(text: l.kidMeetTitle)),
          // the prototype's 300 pt measure (padding, not a max width: the
          // page measures the body's height through it)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              _shown,
              key: ValueKey('meetPage$_page'),
              textAlign: TextAlign.center,
              style: AuraText.play.copyWith(fontSize: 22, height: 1.3),
            ),
          ),
          if (_pages.length > 1)
            StepDots(count: _pages.length, at: _page, onBlue: true),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AuraButton(
            label: l.hearItAgain,
            leading: const Icon(
              Icons.volume_up_rounded,
              size: 26,
              color: AuraColors.navy,
            ),
            color: AuraButtonColor.white,
            onPressed: () => widget.onSay(_shown, tapped: true),
          ),
          _last
              ? AuraButton(label: l.kidMeetStart, onPressed: widget.onStart)
              : AuraButton(label: l.next, onPressed: _next),
        ],
      ),
    );
  }
}
