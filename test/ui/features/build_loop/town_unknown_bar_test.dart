import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:auramath/ui/features/build_loop/ui/site_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shot_helper.dart';

// D-2026-12-24-07 (point 6): the unknown bar has no length and no outline
// until it is answered, or its size gives the answer away. Only a "?".

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async {
    content = await TownContent.load();
    // the kit's own font: the test font's square glyphs overflow the key
    await loadNunito();
  });

  Future<void> pump(WidgetTester t, PlateView v) => t.pumpWidget(
    MaterialApp(
      home: Center(
        child: BarPlate(view: v, compact: false),
      ),
    ),
  );

  /// The height of the box the "?" sits in: the unknown bar's length.
  double unknownHeight(WidgetTester t) => t.getSize(
    find
        .ancestor(
          of: find.bySemanticsLabel('the unknown'),
          matching: find.byType(SizedBox),
        )
        .first,
  ).height;

  testWidgets('the mayor’s house: the whole is a "?" with no outline and no '
      'length, until the child answers', (t) async {
    for (final def in content.piecesOf('B01')) {
      for (final band in ['A', 'B', 'C', 'D']) {
        final e = Problem(def, band, def.band(band).firstPlay);
        await pump(t, HousePlate(e, null));
        expect(find.bySemanticsLabel('the unknown'), findsOneWidget);
        expect(find.byType(DashedBorder), findsNothing, reason: def.id);
        expect(unknownHeight(t), lessThan(40), reason: def.id);
        await pump(t, HousePlate(e, e.answer));
        expect(find.bySemanticsLabel('the unknown'), findsNothing);
      }
    }
  });

  testWidgets('every building: the unknown bar is a "?" with no outline '
      'and no length, until the child answers', (t) async {
    final ids = {for (final p in content.problems) p.build}..remove('B01');
    final families = <String>{};
    for (final id in ids) {
      for (final def in content.piecesOf(id)) {
        for (final band in def.bands.keys) {
          final e = Problem(def, band, def.band(band).firstPlay);
          families.add(e.family);
          final p = modelFor(e).plate(null);
          await pump(t, ModelPlate(p, e.unit, band: band));
          // the only dashed edges left: a known "less" piece's
          final known = p.cols
              .expand((c) => c)
              .where((s) => !s.open && s.cls == 'd dgap')
              .length;
          expect(
            find.byType(DashedBorder),
            findsNWidgets(known),
            reason: '${def.id}/$band (${e.family})',
          );
          expect(
            unknownHeight(t),
            lessThan(40),
            reason: '${def.id}/$band (${e.family})',
          );
        }
      }
    }
    expect(families, containsAll(['PW', 'PM', 'CE']));
  });
}
