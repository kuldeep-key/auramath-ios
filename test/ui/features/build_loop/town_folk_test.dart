import 'package:auramath/ui/features/build_loop/game/town_world.dart';
import 'package:flutter_test/flutter_test.dart';

/// How the townsfolk move: people walk and stand, only animals hop.
void main() {
  final walker = folk.firstWhere((f) => f.stroll > 0);
  final stander = folk.firstWhere((f) => f.person && f.stroll == 0);
  // one whole stroll, there and back, in small steps of time
  const dt = 0.02;
  final all = [for (var t = 0.0; t < 80; t += dt) walker.at(t)];

  test('a walker has legs to walk on', () {
    expect(walker.person, isTrue);
    expect(walker.rig, isNotNull);
    expect(all.every((n) => n.stride != null), isTrue);
  });

  test('it walks at one calm pace, and never jumps or slides back', () {
    var fastest = 0.0;
    for (var i = 1; i < all.length; i++) {
      final v = (all[i].wx - all[i - 1].wx).abs() / dt;
      if (v > fastest) fastest = v;
    }
    // about a body's height in under two seconds, never a dash
    expect(fastest, lessThan(1.5));
    expect(fastest, greaterThan(1.3));
    // it keeps to its stretch of the lane
    for (final n in all) {
      expect(n.wx, inInclusiveRange(walker.wx - 9.001, walker.wx + 9.001));
      expect(n.wy, walker.wy);
    }
  });

  test('it stands a while at each end, and turns round there', () {
    // standing: the frames in which it does not move
    var still = 0, turned = 0;
    for (var i = 1; i < all.length; i++) {
      final moved = (all[i].wx - all[i - 1].wx).abs() > 1e-9;
      if (!moved) still++;
      // it faces another way than a moment ago only while standing
      if (all[i].face.sign != all[i - 1].face.sign) {
        expect(moved, isFalse, reason: 'it turns standing, not walking');
        turned++;
      }
    }
    expect(still * dt, greaterThan(5), reason: 'a rest at an end');
    expect(turned, greaterThanOrEqualTo(2));
  });

  test('it faces the way it goes', () {
    for (var i = 1; i < all.length; i++) {
      final dx = all[i].wx - all[i - 1].wx;
      if (dx.abs() < 1e-6) continue;
      expect(all[i].face.sign, dx.sign);
    }
  });

  test('the legs follow the ground: a step for each unit walked', () {
    // the feet change over (the stride changes sign) once a step
    var steps = 0;
    var ground = 0.0;
    for (var i = 1; i < all.length; i++) {
      ground += (all[i].wx - all[i - 1].wx).abs();
      if (all[i].stride!.sign != all[i - 1].stride!.sign) steps++;
    }
    expect(steps / ground, closeTo(1, 0.15));
  });

  test('standing, its legs are still and it is on the ground', () {
    for (var i = 1; i < all.length; i++) {
      if ((all[i].wx - all[i - 1].wx).abs() > 1e-9) continue;
      if ((all[i - 1].wx - all[i > 1 ? i - 2 : 0].wx).abs() > 1e-9) continue;
      expect(all[i].lift, 0);
      expect(all[i].tilt, 0);
      expect(all[i].stride, all[i - 1].stride);
    }
  });

  test('it barely rises as it walks: a step, not a bounce', () {
    for (final n in all) {
      expect(n.lift, inInclusiveRange(0, 0.6));
      expect(n.tilt.abs(), lessThan(0.04));
    }
  });

  test('a person standing never hops', () {
    for (var t = 0.0; t < 60; t += 0.05) {
      final n = stander.at(t);
      expect(n.lift, 0);
      expect(n.wx, stander.wx);
      expect(n.tilt.abs(), lessThan(0.05));
    }
  });

  test('the hens still hop and change pose', () {
    final hen = folk.firstWhere((f) => f.art.startsWith('n-hen'));
    var hopped = false, posed = false;
    for (var t = 0.0; t < 60; t += 0.05) {
      final n = hen.at(t);
      if (n.lift > 1) hopped = true;
      if (n.art != hen.art) posed = true;
    }
    expect(hopped, isTrue);
    expect(posed, isTrue);
  });

  test('a cow never hops; it grazes and looks up', () {
    for (final cow in folk.where((f) => f.art.startsWith('n-cow'))) {
      var grazed = false;
      for (var t = 0.0; t < 60; t += 0.05) {
        final n = cow.at(t);
        expect(n.lift, 0);
        if (n.art != cow.art) grazed = true;
      }
      expect(grazed, isTrue);
    }
  });

  test('a change of pose fades over several frames, never in one', () {
    for (final f in folk.where((f) => f.alt != null)) {
      const dt = 1 / 60;
      var fading = 0;
      var last = f.at(0);
      for (var t = dt; t < 60; t += dt) {
        final n = f.at(t);
        // what shows of each picture moves a little each frame
        double shown(String k, ({String art, String? other, double mix}) x) =>
            (x.art == k ? 1 - x.mix : 0) + (x.other == k ? x.mix : 0);
        for (final k in [f.art, f.alt!]) {
          final a = shown(k, (art: last.art, other: last.other, mix: last.mix));
          final b = shown(k, (art: n.art, other: n.other, mix: n.mix));
          expect((a - b).abs(), lessThan(0.15), reason: '${f.art} at $t');
        }
        if (n.mix > 0.05) fading++;
        last = n;
      }
      expect(fading, greaterThan(0));
    }
  });
}
