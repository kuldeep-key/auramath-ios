import 'dart:math';

import 'package:flutter/foundation.dart';

import 'build_loop_content.dart';

// DEV SLICE (flag `build_loop`) — the town's state for one visit: which
// jobs are built. In-memory only; the real loop persists progress through
// the session/journey (a noted follow-up).
class BuildLoopController extends ChangeNotifier {
  BuildLoopController({int? seed}) : _rng = Random(seed);

  final Random _rng;
  final Set<String> _built = {};

  bool isBuilt(String id) => _built.contains(id);
  int get builtCount => _built.length;
  int get jobCount => buildJobs.length;
  bool get allBuilt => _built.length == buildJobs.length;

  /// The job's answer cards in a stable random order for one playing.
  List<int> cards(BuildJob job) => job.cardValues.toList()..shuffle(_rng);

  /// Mark a job built (an answer was right). Idempotent.
  void markBuilt(String id) {
    if (_built.add(id)) notifyListeners();
  }
}
