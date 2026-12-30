import 'package:auramath/ui/core/theme/farm_valley.dart';
import 'package:auramath/ui/features/build_loop/ui/look_picker.dart';
import 'package:auramath/ui/features/build_loop/ui/mayor_card_sheet.dart';
import 'package:auramath/ui/features/child_home/views/journey_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shots.dart';

// The farm valley kit's look picker and mayor card (Figma "mayor-picker"
// and "mayor-card, first build"), with the kit's level ring and "Level N"
// (D-2026-12-24-11), and still no "n of m".

const _colours = [
  Color(0xFFF4C7A1),
  Color(0xFFE0A47A),
  Color(0xFFB9784F),
  Color(0xFF8A5434),
  Color(0xFFF7D9B9),
  Color(0xFFD69A6B),
  Color(0xFFA86A42),
  Color(0xFF6E4127),
];

final _choices = <Choice>[
  for (final (i, c) in _colours.indexed)
    (
      id: 'look-$i',
      label: 'Look ${i + 1}',
      art: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
    ),
];

Widget _card({
  Set<String> deeds = const {'house', 'post'},
  VoidCallback? onPickLook,
  bool? voiceOn,
  ValueChanged<bool>? onVoice,
}) => Scaffold(
  backgroundColor: Fv.leafSoft,
  body: Align(
    alignment: Alignment.bottomCenter,
    child: Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      decoration: const BoxDecoration(
        gradient: Fv.sheetFace,
        borderRadius: BorderRadius.vertical(top: Radius.circular(Fv.rSheet)),
      ),
      child: SingleChildScrollView(
        child: MayorCardSheet(
          town: 'Honeybee Hill',
          deeds: deeds,
          plants: const [(kind: 'Adding', stage: 'sprout')],
          trophies: const [(icon: '🧱', name: 'First Brick')],
          stickers: const [(pic: '📮', who: 'Ollie')],
          lanterns: 1,
          face: (size) => Icon(Icons.face_rounded, size: size),
          onPickLook: onPickLook,
          voiceOn: voiceOn,
          onVoice: onVoice,
          onOk: () {},
        ),
      ),
    ),
  ),
);

/// A phone, as the kit's frames are drawn (390 × 844).
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('the mayor picks a look', () {
    testWidgets('on the kit\'s picker: Bramble asks, the pick shows big', (
      tester,
    ) async {
      _phone(tester);
      String? saved;
      var back = 0;
      await tester.pumpWidget(
        shotApp(
          FarmLookPicker(
            prompt: 'Every mayor looks different. Which one is you?',
            choices: _choices,
            onBack: () => back++,
            onChoose: (id) async => saved = id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Grandpa Bramble'), findsOneWidget);
      expect(
        find.text('Every mayor looks different. Which one is you?'),
        findsOneWidget,
      );
      // nothing picked yet: "This is me!" waits for a pick
      await tester.tap(find.byKey(const Key('choose')));
      await tester.pumpAndSettle();
      expect(saved, isNull);

      await tester.tap(find.byKey(const Key('choice-look-3')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('look-preview')),
          matching: find.byKey(const ValueKey('look-3')),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('choose')));
      await tester.pumpAndSettle();
      expect(saved, 'look-3');

      await tester.tap(find.byKey(const Key('look-back')));
      expect(back, 1);
    });

    testWidgets('Surprise me picks one of the looks', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        shotApp(
          FarmLookPicker(
            prompt: 'Which one is you?',
            choices: _choices,
            onChoose: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      // first run: no way back until a look is picked
      expect(find.byKey(const Key('look-back')), findsNothing);
      await tester.tap(find.byKey(const Key('surprise')));
      await tester.pumpAndSettle();
      final shown = [
        for (final c in _choices)
          if (find
              .descendant(
                of: find.byKey(const Key('look-preview')),
                matching: find.byKey(ValueKey(c.id)),
              )
              .evaluate()
              .isNotEmpty)
            c.id,
      ];
      expect(shown, hasLength(1));
    });

    testWidgets('fits every phone (shots)', (tester) async {
      await shotAllSizes(
        tester,
        'town_look_picker',
        FarmLookPicker(
          prompt: 'Every mayor looks different. Which one is you?',
          choices: _choices,
          current: 'look-1',
          onBack: () {},
          onChoose: (_) async {},
        ),
      );
    });
  });

  group('the mayor card', () {
    testWidgets('the ring, the level and what comes next, in words', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(shotApp(_card()));
      await tester.pumpAndSettle();
      expect(find.text('Maria’s garden'), findsOneWidget);
      expect(
        find.text('Maria would love a garden to grow in.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('mayor-face')), findsOneWidget);
      expect(find.text('Level 2'), findsOneWidget);
      expect(find.text('Busy mayor'), findsOneWidget);
    });

    testWidgets('no next card once the road is done', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        shotApp(_card(deeds: {for (final d in levelDeeds) d.id})),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('road-next')), findsNothing);
      expect(find.text('Level 4'), findsOneWidget);
    });

    testWidgets('Pick another look and the voice switch', (tester) async {
      _phone(tester);
      var looks = 0;
      bool? voice;
      await tester.pumpWidget(
        shotApp(
          _card(
            onPickLook: () => looks++,
            voiceOn: true,
            onVoice: (on) => voice = on,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pick another look'));
      await tester.tap(find.text('Pick another look'));
      expect(looks, 1);
      await tester.ensureVisible(find.byKey(const ValueKey('mayor-voice')));
      await tester.tap(find.byKey(const ValueKey('mayor-voice')));
      expect(voice, isFalse);
    });

    testWidgets('without them, neither shows', (tester) async {
      _phone(tester);
      await tester.pumpWidget(shotApp(_card()));
      await tester.pumpAndSettle();
      expect(find.text('Pick another look'), findsNothing);
      expect(find.byKey(const ValueKey('mayor-voice')), findsNothing);
    });

    testWidgets('fits every phone (shots)', (tester) async {
      await shotAllSizes(
        tester,
        'town_mayor_card',
        _card(onPickLook: () {}, voiceOn: true, onVoice: (_) {}),
      );
    });
  });
}
