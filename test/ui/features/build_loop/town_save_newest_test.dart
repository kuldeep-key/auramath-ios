import 'dart:convert';

import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A server from before the Tricky one and the Kindergarten step past ten
/// refuses the whole town for `day.tricky`, `day.trickyOn` or a skill's
/// `pastTen`. Those go first, so the skills and the day are still kept
/// there, not dropped with them.
void main() {
  test(
    'an older server: the newest fields go, the skills and day stay',
    () async {
      final sent = <Map<String, Object?>>[];
      final client = ApiClient(
        baseUrl: 'http://test',
        bearer: () => 'token',
        client: MockClient((req) async {
          final state = ((jsonDecode(req.body) as Map)['state'] as Map)
              .cast<String, Object?>();
          sent.add(state);
          final day = state['day'];
          final skills = state['skills'];
          final old =
              (day is Map &&
                  (day.containsKey('tricky') || day.containsKey('trickyOn'))) ||
              (skills is List &&
                  skills.any((s) => s is Map && s.containsKey('pastTen')));
          return old
              ? http.Response(
                  '{"detail":"Extra inputs are not permitted"}',
                  400,
                  headers: {'content-type': 'application/json'},
                )
              : http.Response(
                  jsonEncode({'childId': 'c1', 'state': state, 'rev': 1}),
                  200,
                  headers: {'content-type': 'application/json'},
                );
        }),
      );
      final repo = TownRepository(
        client,
        MemoryKeyStore(),
        sendAfter: Duration.zero,
      );
      await repo.save('c1', {
        'savedAt': 100,
        'seeds': 5,
        'skills': [
          {'id': 'add', 'band': 'A', 'pastTen': true},
        ],
        'day': {
          'date': '2026-12-29',
          'playedMs': 10,
          'tricky': 1,
          'trickyOn': 'B02',
        },
      });
      await repo.flush();
      final kept = sent.last;
      expect(kept['seeds'], 5);
      expect(kept['skills'], [
        {'id': 'add', 'band': 'A'},
      ]);
      expect(kept['day'], {'date': '2026-12-29', 'playedMs': 10});
    },
  );
}
