import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

// DEV SLICE (flag `build_loop`) — local content for the build-loop town.
// Served from these consts, NOT from the server: the slice runs on a real
// device with no backend. The problems mirror the spec's Now-scope kinds
// (part-whole, comparison/measurement, total-and-difference). Mistake-based
// distractors, including the comparison keyword trap, are drafted here;
// the real per-problem mistake lists are Julia's content (QST-15/16).

/// How the built piece is drawn: a plain bar (to scale) or a column of
/// place-value blocks.
enum PieceShape { bar, blocks }

/// One wrong answer and the slip it stands for (for a parent note later).
class Distractor {
  const Distractor(this.value, this.why);
  final int value;
  final String why;
}

/// One job in the town: a single bar-model problem that, answered right,
/// builds a game piece sized to the answer.
class BuildJob {
  const BuildJob({
    required this.id,
    required this.title,
    required this.kind,
    required this.question,
    required this.keyword,
    required this.answer,
    required this.unit,
    required this.distractors,
    required this.hint,
    required this.built,
    required this.pieceShape,
    required this.pieceColor,
  });

  final String id;
  final String title;

  /// The structure, shown as a chip ("Part and whole", "Compare", …).
  final String kind;

  /// The word problem. [keyword] inside it is highlighted and, for the
  /// comparison trap, is the word a careless reader acts on wrongly.
  final String question;
  final String keyword;

  final int answer;
  final String unit;

  /// Wrong cards; shown with the answer, in random order.
  final List<Distractor> distractors;

  /// The "Help me" line.
  final String hint;

  /// The "it fits!" line once the piece is built.
  final String built;

  final PieceShape pieceShape;
  final Color pieceColor;

  /// The answer cards' values (answer + distractors), to be shuffled.
  List<int> get cardValues => [answer, for (final d in distractors) d.value];
}

/// The Now-scope jobs. No multiplication / equal-rows (that is Next-term).
const buildJobs = <BuildJob>[
  BuildJob(
    id: 'wall',
    title: 'Build the Wall',
    kind: 'Part and whole',
    question:
        'The wall has a stone part 1 m long and a wood part 2 m long. '
        'How long is the wall altogether?',
    keyword: 'altogether',
    answer: 3,
    unit: 'm',
    distractors: [
      Distractor(2, 'gave the longer part'),
      Distractor(1, 'gave the shorter part'),
    ],
    hint: 'Put the two parts end to end: 1 and 2 make the whole.',
    built: 'It fits! The wall is 3 m long.',
    pieceShape: PieceShape.bar,
    pieceColor: AuraColors.yellow,
  ),
  BuildJob(
    id: 'plank',
    title: 'Measure & Cut',
    kind: 'Compare',
    question:
        'The red plank is 8 cm. The blue plank is 3 cm shorter. '
        'How long is the blue plank?',
    keyword: 'shorter',
    answer: 5,
    unit: 'cm',
    distractors: [
      Distractor(11, 'added instead of taking away (the "shorter" trap)'),
      Distractor(3, 'gave the difference'),
      Distractor(8, 'gave the red plank'),
    ],
    hint: '"Shorter" means take away: start at 8 and go back 3.',
    built: 'It fits! The blue plank is 5 cm.',
    pieceShape: PieceShape.bar,
    pieceColor: AuraColors.blue,
  ),
  BuildJob(
    id: 'order',
    title: 'Fill the Order',
    kind: 'Total and difference',
    question:
        'Two trays hold 16 rolls altogether. The top tray holds 4 more '
        'than the bottom. How many rolls are on the bottom tray?',
    keyword: 'altogether',
    answer: 6,
    unit: '',
    distractors: [
      Distractor(10, 'gave the top tray'),
      Distractor(8, 'split 16 in half, ignoring the 4 more'),
      Distractor(12, 'took 4 from 16 but did not share'),
    ],
    hint: 'Take the 4 extra off 16, then share what is left between two trays.',
    built: 'It fits! The bottom tray has 6 rolls.',
    pieceShape: PieceShape.blocks,
    pieceColor: AuraColors.blue,
  ),
];

BuildJob jobById(String id) => buildJobs.firstWhere((j) => j.id == id);
