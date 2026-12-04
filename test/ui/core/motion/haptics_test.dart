import 'package:auramath/ui/core/motion/haptics.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String?> sent;

  setUp(() {
    sent = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            sent.add(call.arguments as String?);
          }
          return null;
        });
    AuraHaptics.reset();
    AuraHaptics.live = true;
  });

  tearDown(() {
    AuraHaptics.reset();
    AuraHaptics.live = false;
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  /// Plays [run] on [platform] and returns what reached the phone, waiting
  /// out every pattern.
  List<String?> onPhone(TargetPlatform platform, void Function() run) {
    debugDefaultTargetPlatformOverride = platform;
    fakeAsync((clock) {
      run();
      clock.flushMicrotasks();
      clock.elapse(const Duration(seconds: 1));
    });
    return sent.map((s) => s?.replaceFirst('HapticFeedbackType.', '')).toList();
  }

  group('iPhone uses its own patterns', () {
    test('tap is a selection click', () {
      expect(onPhone(TargetPlatform.iOS, AuraHaptics.tap), ['selectionClick']);
    });
    test('right is the success notification', () {
      expect(onPhone(TargetPlatform.iOS, AuraHaptics.right), [
        'successNotification',
      ]);
    });
    test('wrong is the warning, never the harsher error', () {
      expect(onPhone(TargetPlatform.iOS, AuraHaptics.wrong), [
        'warningNotification',
      ]);
    });
    test('award plays three beats in order', () {
      expect(onPhone(TargetPlatform.iOS, AuraHaptics.award), [
        'heavyImpact',
        'successNotification',
        'lightImpact',
      ]);
    });
  });

  group('Android builds patterns from impacts', () {
    test('no Android 11-only notification is ever sent', () {
      final all = onPhone(TargetPlatform.android, () {
        for (final b in Buzz.values) {
          AuraHaptics.beatsFor(b, TargetPlatform.android);
        }
        AuraHaptics.award();
      });
      expect(all, ['heavyImpact', 'heavyImpact', 'heavyImpact']);
      for (final b in Buzz.values) {
        for (final beat in AuraHaptics.beatsFor(b, TargetPlatform.android)) {
          expect(beat.kind, isNot(HapticKind.success));
          expect(beat.kind, isNot(HapticKind.warning));
          expect(beat.kind, isNot(HapticKind.error));
        }
      }
    });
    test('wrong and solved feel different', () {
      expect(
        AuraHaptics.beatsFor(Buzz.wrong, TargetPlatform.android),
        isNot(AuraHaptics.beatsFor(Buzz.solved, TargetPlatform.android)),
      );
    });
  });

  group('rules', () {
    test('fast taps inside the floor are skipped', () {
      final got = onPhone(TargetPlatform.iOS, () {
        AuraHaptics.tap();
        AuraHaptics.tap();
        AuraHaptics.tap();
      });
      expect(got, ['selectionClick']);
    });

    test('a tap after the floor plays', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      fakeAsync((clock) {
        AuraHaptics.tap();
        // the floor is on a real stopwatch, so wait it out for real
        final until = DateTime.now().add(
          const Duration(milliseconds: AuraHaptics.floorMs + 5),
        );
        while (DateTime.now().isBefore(until)) {}
        AuraHaptics.tap();
        clock.flushMicrotasks();
      });
      expect(sent, hasLength(2));
    });

    test('a tap during a pattern does not blur it', () {
      final got = onPhone(TargetPlatform.iOS, () {
        AuraHaptics.award();
        AuraHaptics.tap();
      });
      expect(got, ['heavyImpact', 'successNotification', 'lightImpact']);
    });

    test('a new pattern cancels the rest of the old one', () {
      final got = onPhone(TargetPlatform.iOS, () {
        AuraHaptics.award();
        AuraHaptics.wrong();
      });
      expect(got, ['heavyImpact', 'warningNotification']);
    });

    test('off in tests: counted, never sent', () {
      AuraHaptics.live = false;
      final got = onPhone(TargetPlatform.iOS, AuraHaptics.award);
      expect(got, isEmpty);
      expect(AuraHaptics.latest.value?.buzz, Buzz.award);
    });
  });

  group('the recording label', () {
    testWidgets('names a vibration played while a screen builds', (
      tester,
    ) async {
      AuraHaptics.live = false;
      var award = false;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: HapticTrace(
            child: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                // as a celebration does as it opens
                if (award) AuraHaptics.award();
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      rebuild(() => award = true);
      await tester.pump();
      award = false;
      await tester.pump();
      expect(tester.takeException(), isNull);
      double opacity() =>
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;
      expect(find.text('Vibration: Award'), findsOneWidget);
      expect(opacity(), 1);
      // it fades after a moment, still reading Award as it goes
      await tester.pump(const Duration(seconds: 2));
      expect(opacity(), 0);
      expect(find.text('Vibration: Award'), findsOneWidget);
    });
  });
}
