import 'package:auramath/data/services/voice.dart';
import 'package:auramath/ui/core/parts/speak_button.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/core/theme/farm_valley.dart';
import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The question strip lights each word as it is read. With a voice that
// says when its clip starts and how long it is, the words keep in step
// with the sound; with none, or a slow one, they keep a steady pace.
void main() {
  const question = 'The wall is 3 m tall. How tall is the roof?';
  final words = question.split(' ');
  const lit = Fv.butterTop;

  /// The word lit now (its place in the question), or null.
  int? litWord(WidgetTester tester) {
    for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
      final spans = <TextSpan>[];
      rich.text.visitChildren((s) {
        if (s is TextSpan && s.text != null && s.text!.trim().isNotEmpty) {
          spans.add(s);
        }
        return true;
      });
      if (spans.length != words.length) continue;
      for (var i = 0; i < spans.length; i++) {
        if (spans[i].style?.backgroundColor == lit) return i;
      }
      return null;
    }
    fail('the question is not on screen');
  }

  Future<({TownUi ui, List<String> said})> open(
    WidgetTester tester, {
    ValueNotifier<Reading?>? reading,
  }) async {
    final said = <String>[];
    final ui = TownUi()
      ..speaker = said.add
      ..setStrip(question, const ['wall', 'roof'])
      ..panelOn = true;
    await tester.pumpWidget(
      MaterialApp(
        home: ReadAloud(
          say: said.add,
          reading: reading,
          child: Scaffold(
            body: ListenableBuilder(
              listenable: ui,
              builder: (_, _) => LessonPanel(ui: ui, safeBottom: 0),
            ),
          ),
        ),
      ),
    );
    // the question is read a moment after it appears
    await tester.pump(const Duration(milliseconds: 300));
    expect(said, [question]);
    return (ui: ui, said: said);
  }

  testWidgets('the words wait for the sound, then end with it', (tester) async {
    final reading = ValueNotifier<Reading?>(null);
    await open(tester, reading: reading);

    // asked, but the clip has not started: nothing is lit yet
    expect(litWord(tester), isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(litWord(tester), isNull);

    // the sound starts: the first word, and the rest over the clip's length
    reading.value = (text: question, length: const Duration(seconds: 6));
    await tester.pump();
    expect(litWord(tester), 0);
    await tester.pump(const Duration(seconds: 3));
    expect(litWord(tester), inInclusiveRange(3, 7));
    await tester.pump(const Duration(milliseconds: 2900));
    expect(litWord(tester), words.length - 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(litWord(tester), isNull);
  });

  testWidgets('a short clip is read quickly, a stopped one stops', (
    tester,
  ) async {
    final reading = ValueNotifier<Reading?>(null);
    final t = await open(tester, reading: reading);
    reading.value = (text: question, length: const Duration(seconds: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1950));
    expect(litWord(tester), words.length - 1);
    reading.value = null;
    await tester.pump(const Duration(milliseconds: 100));
    expect(litWord(tester), isNull);

    // read again from the blue key, and stopped part-way (another line)
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump();
    expect(t.said, [question, question]);
    reading.value = (text: question, length: const Duration(seconds: 6));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(litWord(tester), isNotNull);
    reading.value = null;
    await tester.pump();
    expect(litWord(tester), isNull);
    await tester.pump(const Duration(seconds: 8));
    expect(litWord(tester), isNull);
  });

  testWidgets('a voice that never starts: a steady pace after a wait', (
    tester,
  ) async {
    final reading = ValueNotifier<Reading?>(null);
    await open(tester, reading: reading);
    await tester.pump(const Duration(milliseconds: 3400));
    expect(litWord(tester), isNull);
    await tester.pump(const Duration(milliseconds: 200));
    expect(litWord(tester), 0);
    // "The" at the steady pace: 170 + 3 × 55 ms
    await tester.pump(const Duration(milliseconds: 340));
    expect(litWord(tester), 1);
    await tester.pump(const Duration(seconds: 8));
    expect(litWord(tester), isNull);
  });

  testWidgets('a clip that comes late: the words start again with it', (
    tester,
  ) async {
    final reading = ValueNotifier<Reading?>(null);
    await open(tester, reading: reading);
    // no sound after the wait: the steady pace begins by itself
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(litWord(tester), greaterThan(1));
    // then the question's own clip arrives after all
    reading.value = (text: question, length: const Duration(seconds: 6));
    await tester.pump();
    expect(litWord(tester), 0);
    await tester.pump(const Duration(milliseconds: 5900));
    expect(litWord(tester), words.length - 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(litWord(tester), isNull);
  });

  testWidgets('another line takes the voice: the question is not lit', (
    tester,
  ) async {
    final reading = ValueNotifier<Reading?>(null);
    await open(tester, reading: reading);
    // while the question's clip is still on its way, a hint is read
    reading.value = (
      text: 'Look at the bars again.',
      length: const Duration(seconds: 3),
    );
    await tester.pump();
    expect(litWord(tester), isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(litWord(tester), isNull);
    reading.value = null;
    // and the wait that was running does not start the words either
    await tester.pump(const Duration(seconds: 5));
    expect(litWord(tester), isNull);

    // the same while the words were at the steady pace
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(litWord(tester), isNotNull);
    reading.value = (
      text: 'Look at the bars again.',
      length: const Duration(seconds: 3),
    );
    await tester.pump();
    expect(litWord(tester), isNull);
    await tester.pump(const Duration(seconds: 9));
    expect(litWord(tester), isNull);
  });

  testWidgets('no voice that can say when it starts: steady, at once', (
    tester,
  ) async {
    await open(tester);
    expect(litWord(tester), 0);
    await tester.pump(const Duration(milliseconds: 340));
    expect(litWord(tester), 1);
    await tester.pump(const Duration(seconds: 8));
    expect(litWord(tester), isNull);
  });
}
