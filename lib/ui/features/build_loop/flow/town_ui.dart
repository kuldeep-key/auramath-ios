import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../data/town_content.dart';
import '../data/spoken_math.dart';
import '../data/town_spec.dart';
import '../data/worked_steps.dart';
import '../ui/build_stage.dart';
import '../ui/count_board.dart';

// What is on screen over the town, as plain state the widgets draw: the
// fox's helper card, the bottom sheet, the lesson panel with its bar plate
// and number bond, the tab bar, and the passing effects. The flow drives
// it with the same calls the v5 demo makes on its DOM (ask the helper and
// await the tap, open a sheet and await its close), so the story reads the
// same here as there.

/// A button's kind in the farm valley kit: [yellow] is the main (green)
/// button, [white] and [small] the second (cream) one, [butter] a pick,
/// [grey] an off one. (The names are the v5 demo's.)
enum BtnKind { yellow, white, small, grey, butter }

class HelperBtn {
  const HelperBtn(this.label, [this.kind]);
  final String label;
  final BtnKind? kind;
}

class HelperState {
  HelperState(this.text, this.buttons, this.onTap);
  final String text;
  final List<HelperBtn> buttons;
  final void Function(int) onTap;
}

class SheetState {
  SheetState(this.builder, this.tall);
  final WidgetBuilder builder;
  final bool tall;
}

/// The lesson panel's controls: one of these at a time.
sealed class Ctrls {
  const Ctrls();
}

class NoCtrls extends Ctrls {
  const NoCtrls();
}

/// Answer cards (bands A–B, behind `answer_cards`) with "Help me" under
/// them.
class TileCtrls extends Ctrls {
  const TileCtrls(this.values, this.last, this.unit, this.onPick, this.onHelp);
  final List<int> values;
  final int? last;
  final String unit;
  final void Function(int) onPick;
  final VoidCallback? onHelp;
}

/// A number box, Build and the number pad (every band).
class SlotCtrls extends Ctrls {
  const SlotCtrls(
    this.unit,
    this.start,
    this.onBuild,
    this.onType,
    this.onHelp, {
    this.go = 'Build',
    this.maxDigits = 5,
    this.keyHeight,
  });
  final String unit;
  final int? start;

  /// The most digits the pad takes, and its keys' height (null: the
  /// kit's own); QST-11 sets both.
  final int maxDigits;
  final double? keyHeight;

  /// What the button that takes the answer says ("Build"; "Pick" when a
  /// crop is being picked).
  final String go;
  final void Function(int) onBuild;
  final void Function(int?) onType;
  final VoidCallback? onHelp;
}

class WideCtrls extends Ctrls {
  const WideCtrls(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;
}

/// The worked steps, one lit at a time, and Next. With [slot] the step is
/// typed: the answer box, Check and the pad in place of Next; with
/// [count] its blocks show above it, and a tap on them is [onCount].
class StepCtrls extends Ctrls {
  const StepCtrls(
    this.steps,
    this.now,
    this.label,
    this.onNext, {
    this.slot,
    this.count,
    this.onCount,
  });
  final List<String> steps;
  final int now;
  final String label;
  final VoidCallback onNext;
  final SlotCtrls? slot;
  final CountPicture? count;
  final VoidCallback? onCount;
}

class TwoCtrls extends Ctrls {
  const TwoCtrls(this.labels, this.onPick);
  final List<String> labels;
  final void Function(int) onPick;
}

/// Longer choices, one under another (QST-28's questions and sentences).
class ListCtrls extends Ctrls {
  const ListCtrls(this.labels, this.onPick);
  final List<String> labels;
  final void Function(int) onPick;
}

/// Plain choice tiles for a site check.
class AskCtrls extends Ctrls {
  const AskCtrls(this.options, this.last, this.onPick);
  final List<int> options;
  final int? last;
  final void Function(int) onPick;
}

/// The bar plate's content: the mayor's house (parts stacked beside the
/// whole, drawn at the child's answer) or a build's bar picture.
sealed class PlateView {
  const PlateView();
}

class HousePlate extends PlateView {
  const HousePlate(this.problem, this.value);
  final Problem problem;
  final int? value;
}

class ModelPlate extends PlateView {
  const ModelPlate(this.plate, this.unit, {this.band});
  final Plate plate;
  final String unit;

  /// The problem's band (null: not known), for QST-09's blocks.
  final String? band;
}

class TownUi extends ChangeNotifier {
  bool _gone = false;

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }

  /// The game's clock can tick while Flutter is building a frame; a
  /// change made then is told to the widgets once the frame is done.
  @override
  void notifyListeners() {
    if (_gone) return;
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      binding.addPostFrameCallback((_) {
        if (!_gone) super.notifyListeners();
      });
      return;
    }
    super.notifyListeners();
  }

  // ── voice ──
  void Function(String text)? speaker;

  /// Reads a line in a town character's own voice (a voice id from
  /// [townVoiceOf]); null when the voice cannot, and [speaker] reads it.
  void Function(String text, String voiceId)? speakerAs;
  VoidCallback? silencer;

  /// Wakes a voice that rested after a slow line (see [ReadAloud.wake]).
  VoidCallback? waker;

  /// Whether a line is playing now (the app's voice); null with none.
  ValueListenable<bool>? speaking;
  DateTime? _saidAt;

  /// The grown-up's Read aloud for this child: with it off the town is
  /// quiet, and reads only what the child asks for (a tap on a speaker).
  bool readAloud = true;

  /// This phone's own settings: bigger answers to tap, and stripes and
  /// dots on the bars as well as colours.
  bool biggerKeys = false, barPatterns = false;

  /// Question spec v0.6 parts the server has turned on (all off: the
  /// town as the demo has it).
  TownSpec spec = const TownSpec();

  /// The child's band, for the words a sum is said in (QST-32).
  String band = 'B';

  /// Reads [text] aloud (the demo's `B`): by itself only with Read aloud
  /// on; always when [asked] for. [voice] is the character saying it
  /// (Ollie's, Nana Rosa's); none is Grandpa Bramble.
  void say(String text, {bool asked = false, String? voice}) {
    if (text.trim().isEmpty || !(readAloud || asked)) return;
    // QST-32: symbols said as words, never by their names
    final sp = speaker;
    if (sp == null) return;
    final now = DateTime.now();
    // a card's own line, read as it opened (ask): not said a second time
    if (!asked &&
        text == _cardLine &&
        _cardAt != null &&
        now.difference(_cardAt!).inMilliseconds < 1500) {
      return;
    }
    _saidAt = now;
    final as = speakerAs;
    if (voice != null && as != null) {
      return as(spokenSymbols(text, band), voice);
    }
    sp(spokenSymbols(text, band));
  }

  /// The line of the card [ask] opened last, and when.
  String? _cardLine;
  DateTime? _cardAt;

  void hush() => silencer?.call();

  /// Waits for the line just said to be heard out before what follows
  /// moves on (Hard, 30 Dec: a card closed while its line was still
  /// being read): at least [min] ms, and while the voice plays, up to
  /// [max] ms in all. A line said a moment ago is given a little time to
  /// start (its sound is fetched first). With no voice, just [min].
  Future<void> spoken({int min = 1400, int max = 9000}) async {
    final start = DateTime.now();
    int gone() => DateTime.now().difference(start).inMilliseconds;
    await Future<void>.delayed(Duration(milliseconds: min));
    final s = speaking, at = _saidAt;
    if (s == null || at == null) return;
    // the line was said for this card (just before the wait), not long ago
    if (start.difference(at).inMilliseconds > 1500) return;
    while (!s.value && gone() < math.min(max, min + 1500)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    while (s.value && gone() < max) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  // ── the big modes ──
  bool building = false;
  bool buildLite = false;
  bool sunset = false;
  bool grown = false;
  bool goodnight = false;

  /// The rest halfway through the day: the night screen's look, with the
  /// sun kept up for later ([goodnight] is true with it).
  bool resting = false;
  bool get hudHidden => building || buildLite || sunset;

  // ── hud ──
  /// The town's name: a sign the child picked, or one they typed.
  String townName = 'Sunny Meadow';
  int seeds = 0;
  double growth = 0; // 0..2; the bar is full at 2
  bool homeBtn = false;

  /// The way back to the app's Home before the tab bar (with its own
  /// Home) has come: while the mayor's house is not yet built.
  bool leaveBtn = false;
  bool tabBar = false;
  bool zoomCtl = false;
  bool zoomUp = false;
  bool zoomInDim = false, zoomOutDim = false;
  bool dragTip = false;

  // ── helper (the fox) ──
  HelperState? helper;

  /// Shows the fox saying [text]; with [buttons], completes with the index
  /// tapped (the demo's `V`). With none, completes at once.
  Future<int> ask(String text, [List<HelperBtn> buttons = const []]) {
    // Bramble's card reads itself (Hard and Julia, 30 Dec: a card after a
    // wrong answer stayed silent until the speaker was tapped), unless a
    // line was said for it just now
    final said = _saidAt;
    final now = DateTime.now();
    _cardLine = null;
    if (said == null || now.difference(said).inMilliseconds > 400) {
      say(text);
      // only a line the card did read is held back from a second say
      if (_saidAt != said) {
        _cardLine = text;
        _cardAt = now;
      }
    }
    final done = Completer<int>();
    helper = HelperState(text, buttons, (i) {
      // a card answered stops its line (Hard, 30 Dec)
      if (!done.isCompleted) hush();
      if (!done.isCompleted) done.complete(i);
    });
    notifyListeners();
    if (buttons.isEmpty) done.complete(-1);
    return done.future;
  }

  void hideHelper() {
    if (helper == null) return;
    helper = null;
    notifyListeners();
  }

  // ── bottom sheet ──
  SheetState? sheet;
  bool sheetOpen = false;

  /// Opens a sheet (the demo's `W`); call [closeSheet] to slide it away.
  void openSheet(WidgetBuilder builder, {bool tall = false}) {
    sheet = SheetState(builder, tall);
    sheetOpen = true;
    notifyListeners();
  }

  Future<void> closeSheet() async {
    // a sheet closed stops its line (Hard, 30 Dec)
    if (sheetOpen) hush();
    sheetOpen = false;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!sheetOpen) {
      sheet = null;
      notifyListeners();
    }
  }

  // ── lesson panel (the demo's `za`) ──
  bool panelOn = false;
  bool topOn = false;
  String topTitle = '';
  int topNow = 0, topCount = 0;
  int? topCart; // where the site-check cart sits among the dots
  bool topCartNow = false;
  VoidCallback? onBack;

  bool plateOn = false;
  PlateView? plate;
  bool helped = false;

  bool bondOn = false;
  (int, int) bondParts = (0, 0);
  int? bondWhole;
  String bondMode = '';

  bool stripHidden = true;
  String stripText = '';
  List<String> stripWords = const [];
  int readSeq = 0; // bumps to start a read-aloud with word highlight

  bool frameHidden = true;
  (String, String) frame = ('', '');
  int? frameValue;

  String coach = '';
  Ctrls ctrls = const NoCtrls();

  /// The panel's laid-out height, reported by the widget.
  double panelHeight = 0;

  void step(String title, int now, int count, [int? cart]) {
    topTitle = title;
    topNow = now;
    topCount = count;
    topCart = cart;
    topCartNow = false;
    topOn = true;
    notifyListeners();
  }

  void stepCheck(String title, int at, int count) {
    topTitle = 'Site check';
    topNow = at;
    topCount = count;
    topCart = at;
    topCartNow = true;
    topOn = true;
    notifyListeners();
  }

  void hideChrome() {
    topOn = false;
    plateOn = false;
    bondOn = false;
    notifyListeners();
  }

  /// When the panel last went away, so content that arrives while it is
  /// out of sight is simply there when it comes back.
  DateTime panelClosedAt = DateTime.fromMillisecondsSinceEpoch(0);

  void closePanel() {
    if (panelOn) panelClosedAt = DateTime.now();
    panelOn = false;
    notifyListeners();
  }

  void coachSay(String text) {
    coach = text;
    notifyListeners();
  }

  void clearControls() {
    ctrls = const NoCtrls();
    notifyListeners();
  }

  void showBond((int, int) parts, int? whole, String mode) {
    bondParts = parts;
    bondWhole = whole;
    bondMode = mode;
    bondOn = true;
    notifyListeners();
  }

  void hideBond() {
    if (!bondOn) return;
    bondOn = false;
    notifyListeners();
  }

  void setPlate(PlateView? p) {
    plate = p;
    plateOn = p != null;
    notifyListeners();
  }

  void setStrip(String text, List<String> words) {
    stripText = text;
    stripWords = words;
    stripHidden = false;
    readSeq++;
  }

  void setFrame((String, String) f, int? value) {
    frame = f;
    frameValue = value;
    frameHidden = false;
    notifyListeners();
  }

  /// One fox line and one wide button (the demo's `teach`).
  Future<void> teach(String line, String label) {
    final done = Completer<void>();
    frameHidden = true;
    coach = line;
    say(line);
    ctrls = WideCtrls(label, () {
      if (!done.isCompleted) done.complete();
    });
    panelOn = true;
    notifyListeners();
    return done.future;
  }

  /// Walks the worked steps, one tap each (the demo's `teachSteps`).
  Future<void> teachSteps(
    String line,
    List<String> steps,
    String lastLabel,
    void Function(int) onStep, {
    bool small = false,
  }) async {
    frameHidden = true;
    stripHidden = true;
    coach = small ? '' : line;
    panelOn = true;
    say(line);
    for (var e = 0; e < steps.length; e++) {
      final next = Completer<void>();
      ctrls = StepCtrls(
        steps,
        e,
        e == steps.length - 1 ? lastLabel : 'Next step',
        () {
          if (!next.isCompleted) next.complete();
        },
      );
      onStep(e);
      say(steps[e]);
      notifyListeners();
      await next.future;
    }
  }

  /// For tests: the worked step in use.
  @visibleForTesting
  WorkStep? stepNow;

  /// The worked steps as the design docs set them (doc 3, "Worked steps:
  /// how they play"): one at a time, read aloud; a step with a sum is
  /// typed, with any number of tries, and its number is never shown. In
  /// bands A–B a step missed twice is made smaller (once), or opens its
  /// blocks to tap and count; in C–D every third miss reads it again.
  /// Help reads the step again and is not a miss. [onLast] runs as the
  /// answer sentence shows. [grade] is the problem's band (null: the
  /// child's).
  Future<void> workSteps(
    String line,
    List<WorkStep> given,
    String lastLabel, {
    bool small = false,
    String? grade,
    VoidCallback? onLast,
  }) async {
    const nearly = 'Nearly. Try that step again.';
    const countLine = 'Let’s count the blocks. Tap the green ones.';
    final steps = [...given];
    final twoGrades = const {'A', 'B'}.contains(grade ?? band);
    final title = topTitle;
    final opening = small ? '' : line;
    frameHidden = true;
    stripHidden = true;
    coach = opening;
    panelOn = true;
    say(line);
    steps:
    for (var e = 0; e < steps.length; e++) {
      final s = stepNow = steps[e];
      final last = e == steps.length - 1;
      final shown = [for (final p in steps.take(e)) p.done, s.text];
      final answer = s.answer;
      if (last) onLast?.call();
      say(s.text);
      if (answer == null) {
        final next = Completer<void>();
        ctrls = StepCtrls(shown, e, last ? lastLabel : 'Next step', () {
          if (!next.isCompleted) next.complete();
        });
        notifyListeners();
        await next.future;
        continue;
      }
      var misses = 0, taps = 0;
      var aloud = false;
      CountTask? count;
      var typed = Completer<int>();
      void help() =>
          say(count == null ? s.text : '$countLine ${s.text}', asked: true);
      late SlotCtrls slot;
      void show() {
        final c = count;
        // in tap and count only the step in use shows, under its blocks
        ctrls = StepCtrls(
          c == null ? shown : [s.text],
          c == null ? e : 0,
          'Check',
          () {},
          slot: slot,
          count: c?.after(taps),
          onCount: c == null
              ? null
              : () {
                  // once every part to find is lit, more taps do nothing
                  if (taps >= c.taps.length) return;
                  taps++;
                  if (aloud) {
                    // a new tap stops the last number; never the answer
                    final words = countWords(c, answer);
                    hush();
                    if (words[taps - 1].isNotEmpty) say(words[taps - 1]);
                    if (taps == c.taps.length && words.every((w) => w == '')) {
                      say('You found it! Now try the step again.');
                    }
                  }
                  show();
                },
        );
        notifyListeners();
      }

      for (;;) {
        typed = Completer<int>();
        // a new box for each try: a miss clears what was typed
        slot = SlotCtrls(
          '',
          null,
          (v) {
            if (!typed.isCompleted) typed.complete(v);
          },
          (_) {
            if (count != null) hush();
          },
          help,
          go: 'Check',
          maxDigits: 5,
        );
        show();
        final v = await typed.future;
        hush();
        if (v == answer) break;
        if (isNearMiss(v, answer)) {
          // the digits swapped: not a miss (D-2026-12-24-06)
          coach = nearMissLine;
          say(nearMissLine);
          continue;
        }
        misses++;
        var said = nearly;
        if (count != null) {
          // the taps clear, and this time Bramble counts with the child
          taps = 0;
          aloud = true;
        } else if (twoGrades && misses >= 2) {
          final sum = s.sum;
          final parts = sum == null || s.smaller
              ? const <WorkStep>[]
              : smallSteps(sum, smaller: true);
          if (parts.isNotEmpty) {
            steps.replaceRange(e, e + 1, parts);
            coach = 'Let’s make it smaller.';
            say(coach);
            e--;
            continue steps;
          }
          count = s.count;
          if (count != null) {
            said = countLine;
            topTitle = 'Tap the green ones';
          }
        } else if (!twoGrades && misses % 3 == 0) {
          said = s.text;
        }
        coach = said;
        say(said);
      }
      topTitle = title;
      coach = opening;
    }
  }

  /// QST-28: a choice among longer [labels], one under another.
  Future<int> choose(String line, List<String> labels) {
    final done = Completer<int>();
    stripHidden = true;
    frameHidden = true;
    coach = line;
    say(line);
    ctrls = ListCtrls(labels, (i) {
      hush();
      if (!done.isCompleted) done.complete(i);
    });
    panelOn = true;
    notifyListeners();
    return done.future;
  }

  /// A two-way choice (the demo's `decide`): 0 or 1.
  Future<int> decide(String line, List<String> labels) {
    final done = Completer<int>();
    stripHidden = true;
    frameHidden = true;
    coach = line;
    say(line);
    ctrls = TwoCtrls(labels, (i) {
      hush();
      if (!done.isCompleted) done.complete(i);
    });
    panelOn = true;
    notifyListeners();
    return done.future;
  }

  /// A site-check question with choice tiles (the demo's `ask`).
  Future<int> askTiles(
    String text,
    List<String> words,
    List<int> options, {
    int? last,
    String coachLine = '',
  }) {
    final done = Completer<int>();
    plateOn = false;
    frameHidden = true;
    setStrip(text, words);
    coach = coachLine;
    pickHook = (v) {
      pickHook = null;
      hush();
      if (!done.isCompleted) done.complete(v);
    };
    ctrls = options.isEmpty
        ? const NoCtrls()
        : AskCtrls(options, last, (v) => pickHook?.call(v));
    panelOn = true;
    notifyListeners();
    return done.future;
  }

  /// Answers the open site-check question from outside the panel (a tap
  /// on a cart in the scene).
  void Function(int)? pickHook;

  /// Shows a site-check line with no controls (the demo's `show`).
  void showLine(String text, List<String> words, [String coachLine = '']) {
    plateOn = false;
    frameHidden = true;
    setStrip(text, words);
    coach = coachLine;
    ctrls = const NoCtrls();
    panelOn = true;
    notifyListeners();
  }

  // ── site check scene ──
  WidgetBuilder? siteCheck;
  bool siteCheckOn = false;

  // ── placing a building ──
  bool placeBar = false;
  bool placeButtons = true;
  bool placeFits = false;
  String placeTip = '';
  int placeNudge = 0;
  VoidCallback? onPlaceBack, onPlaceHere;

  /// The place bar's two buttons: Put back / Place here, or for a road
  /// Undo / Done.
  String placeBackLabel = 'Put back', placeHereLabel = 'Place here';

  // ── a build from the catalogue: where its picture and plate stand ──
  BuildStage? stage;

  // ── passing effects ──
  bool finished = false;
  int confetti = 0; // bumps to throw confetti
  int? seedFloat; // "+10 🌱"
  int seedFloatSeq = 0;
  bool wipe = false;
  ({Offset center, double radius})? wash; // the focus wash round a build
  bool washOn = false;

  void change() => notifyListeners();
}
