// USE-11 (US English spec v0.3, 8 Dec): no Australian or British form in
// any word a child or parent sees or hears. The patterns are Appendix T's
// (us_english_patterns.txt); a value that must keep one goes, written in
// full, in us_english_allowlist.txt. Keys and ids are never scanned.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

List<String> _lines(String path) => File(path)
    .readAsLinesSync()
    .where((l) => l.trim().isNotEmpty && !l.startsWith('#'))
    .toList();

final _patterns = [
  for (final p in _lines('test/copy/us_english_patterns.txt'))
    RegExp(p, caseSensitive: false),
];
final _allowed = _lines('test/copy/us_english_allowlist.txt').toSet();

/// Every Australian form in [value], or none when it is allowed.
List<String> _hits(String value) => _allowed.contains(value)
    ? const []
    : [
        for (final p in _patterns)
          for (final m in p.allMatches(value)) m[0]!,
      ];

/// Every string under [node], however deep.
Iterable<String> _strings(Object? node) sync* {
  if (node is String) {
    yield node;
  } else if (node is Map) {
    for (final v in node.values) {
      yield* _strings(v);
    }
  } else if (node is Iterable) {
    for (final v in node) {
      yield* _strings(v);
    }
  }
}

/// The user-facing values USE-11 lists, as (where, value).
Iterable<(String, String)> _values() sync* {
  // the app's text file: every value, never a key or a note
  final arb = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync());
  for (final e in (arb as Map<String, dynamic>).entries) {
    if (!e.key.startsWith('@') && e.value is String) {
      yield ('app_en.arb ${e.key}', e.value as String);
    }
  }

  // the town's content data: every string value (sprites.json is art)
  for (final name in ['content', 'harvest', 'sitechecks']) {
    final data = jsonDecode(
      File('assets/town/data/$name.json').readAsStringSync(),
    );
    for (final s in _strings(data)) {
      yield ('town/data/$name.json', s);
    }
  }

  // string literals in Dart code, outside comments, the generated
  // localizations and the banned-phrase list (which must name them)
  final literal = RegExp(
    r"'(?:[^'\\\n]|\\.)*'"
    '|'
    r'"(?:[^"\\\n]|\\.)*"',
  );
  for (final root in ['lib', 'packages/auramath_engine/lib']) {
    for (final f in Directory(root).listSync(recursive: true)) {
      final path = f.path;
      if (!path.endsWith('.dart') ||
          path.contains('/l10n/') ||
          path.endsWith('line_check.dart')) {
        continue;
      }
      final lines = File(path).readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].trimLeft().startsWith('//')
            ? ''
            : lines[i].split(RegExp(r'\s//')).first;
        for (final m in literal.allMatches(code)) {
          final s = m[0]!;
          yield ('$path:${i + 1}', s.substring(1, s.length - 1));
        }
      }
    }
  }

  // the bundled demo pack: the tutor's lines and each problem's spoken form
  final pack =
      jsonDecode(File('assets/sample_pack/pack.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final e in (pack['lines'] as Map<String, dynamic>).entries) {
    for (final s in _strings(e.value)) {
      yield ('pack.json lines ${e.key}', s);
    }
  }
  for (final p in pack['problems'] as List) {
    final say = (p as Map)['say'];
    if (say is String) yield ('pack.json ${p['id']} say', say);
  }

  // the bundled spec copies: tutor lines, story fields and world names
  YamlMap yaml(String name) =>
      loadYaml(File('assets/spec/$name').readAsStringSync()) as YamlMap;
  final pack2 = (yaml('policy.yaml')['lines'] as YamlMap)['pack'] as YamlList;
  for (final line in pack2.cast<YamlMap>()) {
    yield ('policy.yaml ${line['id']}', line['text'] as String);
    for (final v in _strings(line['variants'])) {
      yield ('policy.yaml ${line['id']} variant', v);
    }
  }
  final stories = yaml('comparison-two-step.yaml')['stories'] as YamlList;
  for (final story in stories.cast<YamlMap>()) {
    for (final e in story.entries) {
      if (e.key == 'id' || e.key == 'source') continue;
      for (final s in _strings(e.value)) {
        yield ('comparison-two-step.yaml ${story['id']} ${e.key}', s);
      }
    }
  }
  Iterable<(String, String)> names(Object? node) sync* {
    if (node is Map) {
      for (final e in node.entries) {
        if (e.key == 'names' && e.value is Map) {
          for (final world in ['detective', 'space']) {
            final n = (e.value as Map)[world];
            if (n is String) yield ('catalogue.yaml names.$world', n);
          }
        } else {
          yield* names(e.value);
        }
      }
    } else if (node is Iterable) {
      for (final v in node) {
        yield* names(v);
      }
    }
  }

  yield* names(yaml('catalogue.yaml'));
}

void main() {
  test('every pattern compiles and the scan reads something', () {
    expect(_patterns, hasLength(greaterThan(40)));
    expect(_values().length, greaterThan(500));
  });

  test('no Australian or British form in user-facing text (USE-11)', () {
    final found = [
      for (final (where, value) in _values())
        for (final hit in _hits(value)) '$where: "$hit" in "$value"',
    ];
    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('the check catches what it should', () {
    for (final bad in [
      'We solve maths cases together.',
      'Which school year is Mia in?',
      'Year 2',
      'Stored in Australia',
      'centimetres',
      'Parents and carers',
      'Keep pace with the NSW syllabus',
      'Have another go',
      'the gum tree',
      'Neighbour towns',
      'a grey tile',
      'Type K for kindergarten',
      'Grade 2',
      'Put a full stop at the end.',
    ]) {
      expect(_hits(bad), isNotEmpty, reason: bad);
    }
    for (final ok in [
      'We solve math cases together.',
      'What grade is Mia in?',
      'Stored on Google Cloud',
      'centimeters',
      'Neighbor towns',
      'Kindergarten',
      '2nd grade',
      'australia-southeast1'.replaceAll('australia', 'us'),
    ]) {
      expect(_hits(ok), isEmpty, reason: ok);
    }
  });
}
