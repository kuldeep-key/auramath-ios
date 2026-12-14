import 'dart:async';

import 'gfx.dart';

// The demo's `M`: run a function from 0 to 1 over a time, eased, on the
// game's own clock, and say when it's done.
class Tweens {
  final _active = <_Tween>[];

  /// With motion reduced, every tween jumps straight to its end.
  bool reduceMotion = false;

  Future<void> run(
    int ms,
    void Function(double t) fn, [
    double Function(double) ease = Ease.outCubic,
  ]) {
    if (reduceMotion || ms <= 0) {
      fn(1);
      return Future.value();
    }
    final t = _Tween(ms / 1000, fn, ease);
    _active.add(t);
    return t.done.future;
  }

  void update(double dt) {
    for (final t in List.of(_active)) {
      t.elapsed += dt;
      final s = (t.elapsed / t.seconds).clamp(0.0, 1.0);
      t.fn(t.ease(s));
      if (s >= 1) {
        _active.remove(t);
        t.done.complete();
      }
    }
  }
}

class _Tween {
  _Tween(this.seconds, this.fn, this.ease);
  final double seconds;
  final void Function(double) fn;
  final double Function(double) ease;
  double elapsed = 0;
  final done = Completer<void>();
}
