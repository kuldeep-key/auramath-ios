import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// From Home's Keep going to the case's question, through what a new child
/// meets first: the case partner (AI-07) and the starting check's sums
/// (SKL-07), typed right.
Future<void> toTheCase(WidgetTester tester) async {
  final question = find.text("Got it, let's draw");
  for (var i = 0; i < 300; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (question.evaluate().isNotEmpty) return;
    final start = find.text("Let's start");
    if (start.evaluate().isNotEmpty) {
      await tester.tap(start.last);
      continue;
    }
    final answer = find
        .byType(Text)
        .evaluate()
        .map((e) => _missing((e.widget as Text).data ?? ''))
        .nonNulls
        .firstOrNull;
    if (answer != null && find.text('0').evaluate().isNotEmpty) {
      for (final d in '$answer'.split('')) {
        await tester.tap(find.text(d).last);
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.tap(find.byIcon(Icons.check_rounded).last);
      await tester.pump(const Duration(seconds: 1));
    }
  }
  fail('never reached the case');
}

/// The missing number in "a + b = ?", "a + ? = c" or "a − b = ?".
int? _missing(String sum) {
  final m = RegExp(
    r'^(\d+|\?)\s*([+−-])\s*(\d+|\?)\s*=\s*(\d+|\?)$',
  ).firstMatch(sum.trim());
  if (m == null) return null;
  final a = int.tryParse(m[1]!), b = int.tryParse(m[3]!);
  final c = int.tryParse(m[4]!);
  final plus = m[2] == '+';
  if (c == null) return plus ? a! + b! : a! - b!;
  if (b == null) return plus ? c - a! : a! - c;
  return plus ? c - b : c + b;
}
