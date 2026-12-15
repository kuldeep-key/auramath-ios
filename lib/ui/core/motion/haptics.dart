import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// What just happened, for a vibration. Screens name the event; this file
/// decides how it feels on each phone (DOCS/AuraMath-Haptics-Plan-1Dec.md).
enum Buzz {
  /// Any button, key, tile or row.
  tap,

  /// A piece leaves the tray under the finger.
  pickUp,

  /// A piece lands in place.
  snap,

  /// A step or an answer is right.
  right,

  /// A wrong move or answer: a nudge, never a buzzer.
  wrong,

  /// A case is finished.
  solved,

  /// A badge, a stop, a land or the streak: the one strong pattern.
  award,
}

/// One of the phone's own preset haptics.
enum HapticKind { selection, light, medium, heavy, success, warning, error }

/// One beat of a pattern: [kind], [at] ms after the event.
typedef Beat = ({int at, HapticKind kind});

/// The app's vibrations, through Flutter's own [HapticFeedback]: no package,
/// no Android VIBRATE permission, and the phone's own touch-feedback or
/// System Haptics setting silences all of it.
///
/// ```dart
/// AuraHaptics.tap();    // a button
/// AuraHaptics.right();  // a right step
/// AuraHaptics.award();  // a badge
/// ```
///
/// Rules: a tap or a pick-up within [floorMs] of the last vibration, or
/// while a pattern is still playing, is skipped, so fast typing never
/// buzzes and a result is never blurred by a tap. A new pattern cancels the
/// rest of the one before.
abstract final class AuraHaptics {
  /// False in tests (`test/flutter_test_config.dart`): events are still
  /// counted in [latest], but nothing reaches the phone and no timer starts.
  static bool live = true;

  /// The last event played and a running count: the on-screen trace
  /// ([HapticTrace]) and tests read it.
  static final ValueNotifier<({Buzz buzz, int n})?> latest = ValueNotifier(
    null,
  );

  /// The shortest gap between a tap and the vibration before it.
  static const floorMs = 50;

  static final _clock = Stopwatch()..start();
  static int _count = 0;
  static int _generation = 0;
  static int _lastAt = -floorMs;
  static int _busyUntil = 0;
  static final _pending = <Timer>[];

  static void tap() => play(Buzz.tap);
  static void pickUp() => play(Buzz.pickUp);
  static void snap() => play(Buzz.snap);
  static void right() => play(Buzz.right);
  static void wrong() => play(Buzz.wrong);
  static void solved() => play(Buzz.solved);
  static void award() => play(Buzz.award);

  /// Plays [buzz] unless a rule above skips it. Never waits, never throws.
  static void play(Buzz buzz) {
    final now = _clock.elapsedMilliseconds;
    if (buzz == Buzz.tap || buzz == Buzz.pickUp) {
      if (now < _busyUntil || now - _lastAt < floorMs) return;
    }
    final beats = beatsFor(buzz, defaultTargetPlatform);
    _lastAt = now;
    _busyUntil = now + beats.last.at;
    latest.value = (buzz: buzz, n: ++_count);
    if (!live) return;
    final generation = ++_generation;
    for (final t in _pending) {
      t.cancel();
    }
    _pending.clear();
    for (final beat in beats) {
      if (beat.at == 0) {
        _send(beat.kind);
      } else {
        _pending.add(
          Timer(Duration(milliseconds: beat.at), () {
            if (generation == _generation) _send(beat.kind);
          }),
        );
      }
    }
  }

  /// The pattern for [buzz] on [platform]. iPhone has success, warning and
  /// error patterns of its own. Android's matching constants need Android
  /// 11 and do nothing below it, and the app supports Android 8, so Android
  /// builds its patterns from impacts, which every version plays.
  static List<Beat> beatsFor(Buzz buzz, TargetPlatform platform) =>
      platform == TargetPlatform.android
      ? switch (buzz) {
          Buzz.tap ||
          Buzz.pickUp => const [(at: 0, kind: HapticKind.selection)],
          Buzz.snap => const [(at: 0, kind: HapticKind.light)],
          Buzz.right => const [
            (at: 0, kind: HapticKind.light),
            (at: 90, kind: HapticKind.heavy),
          ],
          Buzz.wrong => const [
            (at: 0, kind: HapticKind.medium),
            (at: 100, kind: HapticKind.medium),
          ],
          Buzz.solved => const [
            (at: 0, kind: HapticKind.heavy),
            (at: 110, kind: HapticKind.heavy),
          ],
          Buzz.award => const [
            (at: 0, kind: HapticKind.heavy),
            (at: 120, kind: HapticKind.heavy),
            (at: 300, kind: HapticKind.heavy),
          ],
        }
      : switch (buzz) {
          Buzz.tap ||
          Buzz.pickUp => const [(at: 0, kind: HapticKind.selection)],
          Buzz.snap => const [(at: 0, kind: HapticKind.light)],
          Buzz.right => const [(at: 0, kind: HapticKind.success)],
          Buzz.wrong => const [(at: 0, kind: HapticKind.warning)],
          Buzz.solved => const [
            (at: 0, kind: HapticKind.success),
            (at: 150, kind: HapticKind.medium),
          ],
          Buzz.award => const [
            (at: 0, kind: HapticKind.heavy),
            (at: 120, kind: HapticKind.success),
            (at: 370, kind: HapticKind.light),
          ],
        };

  static void _send(HapticKind kind) {
    try {
      unawaited(
        switch (kind) {
          HapticKind.selection => HapticFeedback.selectionClick(),
          HapticKind.light => HapticFeedback.lightImpact(),
          HapticKind.medium => HapticFeedback.mediumImpact(),
          HapticKind.heavy => HapticFeedback.heavyImpact(),
          HapticKind.success => HapticFeedback.successNotification(),
          HapticKind.warning => HapticFeedback.warningNotification(),
          HapticKind.error => HapticFeedback.errorNotification(),
        }.catchError((Object _) {}),
      );
    } on Object {
      // no haptics on this phone: a vibration is only ever extra
    }
  }

  /// Back to a fresh start, for tests.
  @visibleForTesting
  static void reset() {
    for (final t in _pending) {
      t.cancel();
    }
    _pending.clear();
    _lastAt = -floorMs;
    _busyUntil = 0;
    _count = 0;
    _generation = 0;
    latest.value = null;
  }
}

/// A small label at the top of the screen naming each vibration as it
/// plays, for screen recordings: a simulator cannot vibrate. Only built
/// with `--dart-define=HAPTIC_TRACE=true`; never in a store build.
class HapticTrace extends StatefulWidget {
  const HapticTrace({super.key, required this.child});

  /// On when the build asks for it.
  static const enabled = bool.fromEnvironment('HAPTIC_TRACE');

  final Widget child;

  @override
  State<HapticTrace> createState() => _HapticTraceState();
}

class _HapticTraceState extends State<HapticTrace> {
  ({Buzz buzz, int n})? _shown;

  /// The last one shown: it stays written while the label fades out.
  ({Buzz buzz, int n})? _last;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    AuraHaptics.latest.addListener(_changed);
  }

  /// Screens often vibrate while they build (a wrong move seen in
  /// `didUpdateWidget`, a celebration opening); the label waits for the
  /// frame to end then, since a widget cannot change mid-build.
  void _changed() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _show());
    } else {
      _show();
    }
  }

  void _show() {
    if (!mounted) return;
    _hide?.cancel();
    setState(() => _shown = _last = AuraHaptics.latest.value);
    _hide = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _shown = null);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    AuraHaptics.latest.removeListener(_changed);
    super.dispose();
  }

  static String _label(Buzz b) => switch (b) {
    Buzz.tap => 'Tap',
    Buzz.pickUp => 'Pick up',
    Buzz.snap => 'Snap',
    Buzz.right => 'Right',
    Buzz.wrong => 'Wrong',
    Buzz.solved => 'Case solved',
    Buzz.award => 'Award',
  };

  @override
  Widget build(BuildContext context) {
    final s = _last;
    final strong = s != null && (s.buzz == Buzz.award || s.buzz == Buzz.solved);
    final beats = s == null
        ? ''
        : AuraHaptics.beatsFor(
            s.buzz,
            defaultTargetPlatform,
          ).map((b) => b.kind.name).join(' · ');
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: MediaQuery.paddingOf(context).top + 4,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: AnimatedOpacity(
                opacity: _shown == null ? 0 : 1,
                duration: const Duration(milliseconds: 150),
                child: Container(
                  key: ValueKey(s?.n),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: strong
                        ? const Color(0xFFFFC83D)
                        : const Color(0xE60F2347),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: DefaultTextStyle(
                    style: TextStyle(
                      color: strong ? const Color(0xFF3A2A00) : Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.none,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        Icon(
                          Icons.vibration,
                          size: 16,
                          color: strong
                              ? const Color(0xFF3A2A00)
                              : Colors.white,
                        ),
                        Text(s == null ? '' : 'Vibration: ${_label(s.buzz)}'),
                        Text(
                          beats,
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
