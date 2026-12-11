import 'package:auramath/ui/features/lesson/view_models/model_build.dart';
import 'package:flutter_test/flutter_test.dart';

/// QST-08 (§6.3.2): how much of the model the app draws vs the child
/// builds, by band — and BLD-13, the unknown has no length before the
/// answer, at every band.
void main() {
  test('the band build table climbs A→D', () {
    final a = modelBuildForBand('A');
    expect(a.appDrawsKnownBars, isTrue);
    expect(a.blankBoard, isFalse);

    final b = modelBuildForBand('B');
    expect(b.appDrawsKnownBars, isTrue);
    expect(b.childChoosesRelation, isTrue); // longer or shorter

    final c = modelBuildForBand('C');
    expect(c.childPlacesBars, isTrue);
    expect(c.appDrawsKnownBars, isFalse);

    final d = modelBuildForBand('D');
    expect(d.blankBoard, isTrue); // today's full flow
  });

  test('BLD-13: the unknown has no length until the answer, every band', () {
    expect(unknownHasLength(answered: false), isFalse);
    expect(unknownHasLength(answered: true), isTrue);
  });
}
