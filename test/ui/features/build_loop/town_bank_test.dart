import 'dart:convert';
import 'dart:io';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/ui/features/build_loop/data/story_rules.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'town_harness.dart';

// QST-22: no model call in any build a child uses; every problem from the
// versioned bank, passing the checks; nothing kept that carries the
// child's seed or problem history.

void main() {
  test('no model SDK in the app, and no model endpoint in its code', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final sdk in [
      'google_generative_ai',
      'firebase_vertexai',
      'firebase_ai',
      'openai',
      'anthropic',
      'langchain',
    ]) {
      expect(pubspec, isNot(contains(sdk)), reason: sdk);
    }
    final hosts = RegExp(
      r'generativelanguage\.googleapis|aiplatform\.googleapis|api\.openai\.com|api\.anthropic\.com',
    );
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      expect(hosts.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  testWidgets('the town names its bank, and every story in it may be served', (
    tester,
  ) async {
    final c = (await tester.runAsync(TownContent.load))!;
    expect(c.bankVersion, contains('bank.json@'));
    for (final def in c.problems) {
      for (final band in def.bands.keys) {
        for (final set in def.band(band).sets) {
          final e = Problem(def, band, set);
          expect(servable(e.text, band), isTrue, reason: '${def.id}/$band');
        }
      }
    }
  });

  testWidgets('what the town keeps has no seed and no number sets', (
    tester,
  ) async {
    final h = TownHarness(tester, 'bank');
    final kept = <Object?>[];
    final client = ApiClient(
      baseUrl: 'http://test',
      bearer: () => 'token',
      client: MockClient((req) async {
        if (req.method == 'PUT') kept.add(jsonDecode(req.body));
        return http.Response(
          jsonEncode({'childId': 'c1', 'state': null, 'rev': 0}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final store = MemoryKeyStore();
    final repo = TownRepository(client, store, sendAfter: Duration.zero);
    await h.open(startInTown: true, repository: repo, childId: 'c1');
    await h.settle(500, 3);
    expect(h.flow.session.bankVersion, contains('bank.json@'));
    await h.tap('Build', exact: true);
    await h.tap('Farm');
    await h.tap('Vegetable patch');
    await h.tap('Place it');
    await h.settle();
    await h.tap('Place here');
    await h.tap('Let’s build');
    await h.settle(700, 6);
    await h.answer(h.flow.session.log.last.answer);
    await h.settle(500, 3);
    await tester.runAsync(repo.flush);
    expect(kept, isNotEmpty);
    // the random seed and the served number sets stay on the phone. (The
    // town's own record, kept for the grown-up report, has each piece's
    // tries: that is the child's data, not an event; reported 23 Dec.)
    const banned = {'seed', 'rngSeed', 'slots', 'numbers'};
    void walk(Object? v, String at) {
      if (v is Map) {
        for (final e in v.entries) {
          expect(banned, isNot(contains('${e.key}')), reason: '$at.${e.key}');
          walk(e.value, '$at.${e.key}');
        }
      } else if (v is List) {
        for (final x in v) {
          walk(x, at);
        }
      }
    }

    for (final s in kept) {
      walk(s, 'town');
    }
    await h.close();
  });
}
