// QST-08 — who builds the model, by band (§6.3.2). How much of the model
// the app draws, and how much the child builds, climbs from band A (the
// app draws the known bars, the child only answers) to band D (a blank
// board, the child draws everything). This is pure data: the engine's
// step selection is keyed on band from this table (injection point in the
// engine's build flow; band comes from QST-25 serving).
//
// One invariant holds at every band (BLD-13, v5 B2): the unknown bar has
// NO length or outline until the child answers — see [unknownHasLength].

/// What the app draws and what the child does at the model step, per band.
class ModelBuild {
  const ModelBuild({
    required this.appDrawsKnownBars,
    required this.childChoosesRelation,
    required this.childPlacesBars,
    required this.blankBoard,
  });

  /// Band A–B: the app draws the known bar(s) for the child.
  final bool appDrawsKnownBars;

  /// Band B: the child taps whether the other bar is longer or shorter.
  final bool childChoosesRelation;

  /// Band C: the child places and names the bars from pieces.
  final bool childPlacesBars;

  /// Band D: a blank board — the child draws, names and sizes every bar
  /// (today's full flow).
  final bool blankBoard;
}

/// The §6.3.2 table. [band] is 'A'|'B'|'C'|'D' (QST-25).
ModelBuild modelBuildForBand(String band) => switch (band) {
  'A' => const ModelBuild(
    appDrawsKnownBars: true,
    childChoosesRelation: false,
    childPlacesBars: false,
    blankBoard: false,
  ),
  'B' => const ModelBuild(
    appDrawsKnownBars: true,
    childChoosesRelation: true,
    childPlacesBars: false,
    blankBoard: false,
  ),
  'C' => const ModelBuild(
    appDrawsKnownBars: false,
    childChoosesRelation: false,
    childPlacesBars: true,
    blankBoard: false,
  ),
  _ => const ModelBuild(
    appDrawsKnownBars: false,
    childChoosesRelation: false,
    childPlacesBars: false,
    blankBoard: true,
  ),
};

/// BLD-13, at every band: the unknown bar has no length or outline before
/// the child answers. Always false until the answer — never band- or
/// step-dependent.
bool unknownHasLength({required bool answered}) => answered;
