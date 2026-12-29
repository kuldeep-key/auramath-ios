import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:auramath/ui/features/build_loop/ui/block_overlay.dart';
import 'package:auramath/ui/features/build_loop/ui/lesson_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// QST-09: in bands A–B, known bars are drawn as blocks (behind block_bars).

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());

  Problem house(String band) {
    final def = content.piecesOf('B01').first;
    return Problem(def, band, def.band(band).firstPlay);
  }

  Iterable<BlockOverlay> overlays(WidgetTester t) => t
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .expand((c) => [c.painter, c.foregroundPainter])
      .whereType<BlockOverlay>();

  Future<void> pump(WidgetTester t, PlateView v, {required bool on}) =>
      t.pumpWidget(
        MaterialApp(
          home: Center(
            child: BarPlate(view: v, compact: false, blockBars: on),
          ),
        ),
      );

  testWidgets('band A: blocks with cube seams on each known part', (t) async {
    final e = house('A');
    await pump(t, HousePlate(e, null), on: true);
    final o = overlays(t).toList();
    expect(o.map((b) => b.value), containsAll(e.parts.map((p) => p.value)));
    expect(o.every((b) => b.seams), isTrue);
  });

  testWidgets('band B: blocks, the rods smooth', (t) async {
    await pump(t, HousePlate(house('B'), null), on: true);
    final o = overlays(t);
    expect(o, isNotEmpty);
    expect(o.any((b) => b.seams), isFalse);
  });

  testWidgets('bands C–D, or the flag off: plain bars', (t) async {
    await pump(t, HousePlate(house('C'), null), on: true);
    expect(overlays(t), isEmpty);
    await pump(t, HousePlate(house('A'), null), on: false);
    expect(overlays(t), isEmpty);
  });

  testWidgets('the unknown has no blocks until it is answered', (t) async {
    final e = house('A');
    await pump(t, HousePlate(e, null), on: true);
    expect(overlays(t).map((b) => b.value), isNot(contains(e.answer)));
    await pump(t, HousePlate(e, e.answer), on: true);
    expect(overlays(t).map((b) => b.value), contains(e.answer));
  });

  test('a build\'s bar knows its band', () {
    const p = ModelPlate(Plate([], [], '', false, 1), 'cm', band: 'A');
    expect(p.band, 'A');
    expect(blockBand('A') && blockBand('B'), isTrue);
    expect(blockBand('C') || blockBand('D'), isFalse);
  });
}
