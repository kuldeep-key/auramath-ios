import 'dart:convert';
import 'dart:io';

import 'package:auramath/ui/core/parts/aura_button.dart';
import 'package:auramath/ui/core/parts/keypad.dart';
import 'package:auramath/ui/core/theme/app_theme.dart';
import 'package:auramath_engine/auramath_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rules every child screen keeps, checked where they live: 56 pt targets
/// (NFR-02), nothing red (NFR-03), no scores or ranks (REW-03).
void main() {
  /// Red: a strong colour within a few degrees of pure red. The coral the
  /// design uses for a field to fix (hue about 12°) is not.
  bool isRed(Color c) {
    final hsv = HSVColor.fromColor(c);
    return (hsv.hue < 8 || hsv.hue > 340) &&
        hsv.saturation > 0.5 &&
        hsv.value > 0.3;
  }

  test('no colour in the palette or the theme is red (NFR-03)', () {
    final tokens = File('lib/ui/core/theme/tokens.dart').readAsStringSync();
    final colors = [
      for (final m in RegExp(r'0x([0-9A-Fa-f]{8})').allMatches(tokens))
        Color(int.parse(m[1]!, radix: 16)),
    ];
    expect(colors, isNotEmpty);
    expect(colors.where(isRed), isEmpty);
    final scheme = buildAuraTheme().colorScheme;
    expect(isRed(scheme.error), isFalse, reason: 'Material error red');
  });

  test('no colour drawn on a child screen is red (NFR-03): the art, the '
      'path, the tutors and every child feature, not just the palette', () {
    final dirs = [
      'lib/ui/core',
      'lib/ui/features/child_home',
      'lib/ui/features/lesson',
      'lib/ui/features/quick_sums',
      'lib/ui/features/pairing',
    ];
    final found = <String>[];
    for (final d in dirs) {
      for (final f in Directory(d).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final src = f.readAsStringSync();
        for (final m in RegExp(
          r'#([0-9A-Fa-f]{6})\b|0x[Ff]{2}([0-9A-Fa-f]{6})\b',
        ).allMatches(src)) {
          final hex = m[1] ?? m[2]!;
          if (isRed(Color(int.parse('FF$hex', radix: 16)))) {
            found.add('${f.path}: #$hex');
          }
        }
      }
    }
    expect(found, isEmpty);
  });

  testWidgets("keypad keys and buttons are 56 pt or more (NFR-02)", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AuraButton(label: 'Next', onPressed: () {}),
              Keypad(onChanged: (_) {}, onCheck: (_) {}),
            ],
          ),
        ),
      ),
    );
    for (final f in [
      for (final d in '0123456789'.split('')) find.text(d),
      find.byIcon(Icons.check_rounded),
      find.text('Next'),
    ]) {
      final tap = find.ancestor(of: f, matching: find.byType(Semantics)).first;
      final size = tester.getSize(tap);
      expect(size.height, greaterThanOrEqualTo(56), reason: '$f');
      expect(size.width, greaterThanOrEqualTo(56), reason: '$f');
    }
  });

  test('no child copy keeps score (REW-03)', () {
    final arb =
        jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
            as Map<String, Object?>;
    final score = RegExp(
      r'\d+\s*(of|out of|/)\s*\d+|\bscore|\bpoints?\b|\d+\s*%|\brank',
      caseSensitive: false,
    );
    final child = {
      for (final MapEntry(:key, :value) in arb.entries)
        if (!key.startsWith('@') &&
            (key.startsWith('kid') ||
                key.startsWith('lesson') ||
                key.startsWith('timeUp') ||
                key.startsWith('kept')))
          key: '$value',
    };
    expect(child, isNotEmpty);
    expect({
      for (final MapEntry(:key, :value) in child.entries)
        // "No score." says there isn't one
        if (score.hasMatch(value.replaceAll('No score.', ''))) key: value,
    }, isEmpty);
  });

  test('draft child copy avoids policy forbidden_phrases, and AI-07\'s: '
      'no friend, no feelings, no guilt', () {
    final policy = Policy.fromYaml(
      File('assets/spec/policy.yaml').readAsStringSync(),
    );
    final forbidden = [
      ...policy.forbiddenPhrases,
      // AI-07 (spec ai_and_online.feature @AI-07)
      'sad without',
    ];
    expect(forbidden, containsAll(['great job', 'try again', 'wrong']));
    final arb =
        jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
            as Map<String, Object?>;
    final drafts = {
      for (final MapEntry(:key, :value) in arb.entries)
        if (!key.startsWith('@') &&
            '${(arb['@$key'] as Map?)?['description']}'.startsWith('DRAFT'))
          key: '$value'.toLowerCase(),
    };
    expect(drafts, isNotEmpty);
    expect({
      for (final MapEntry(:key, :value) in drafts.entries)
        for (final f in forbidden)
          // a grown-up screen may say "try again" (US English spec, A-42)
          if (value.contains(f) && !(key.startsWith('gu') && f == 'try again'))
            key: f,
    }, isEmpty);
  });
}
