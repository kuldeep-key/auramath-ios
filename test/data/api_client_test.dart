import 'dart:async';

import 'package:auramath/data/services/api.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient clientFor(
  Future<http.Response> Function(http.Request) handler, {
  void Function()? onUnauthorized,
}) => ApiClient(
  baseUrl: 'http://test',
  bearer: () => 'tok',
  client: MockClient(handler),
  onUnauthorized: onUnauthorized,
  timeout: const Duration(milliseconds: 50),
);

void main() {
  test(
    'sends the bearer token and JSON, and returns the JSON answer',
    () async {
      late http.Request seen;
      final c = clientFor((r) async {
        seen = r;
        return http.Response('{"ok":true}', 200);
      });
      expect(await c.post('/api/x', {'a': 1}), {'ok': true});
      expect(seen.headers['Authorization'], 'Bearer tok');
      expect(seen.body, '{"a":1}');
    },
  );

  test("a non-2xx answer throws with the server's own message", () async {
    final c = clientFor((_) async => http.Response('{"error":"no"}', 409));
    await expectLater(
      c.get('/api/x'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.message, 'message', 'no'),
      ),
    );
  });

  test('no answer is an offline ApiException, never a hang', () async {
    final c = clientFor((_) => Completer<http.Response>().future);
    await expectLater(
      c.get('/api/x'),
      throwsA(isA<ApiException>().having((e) => e.offline, 'offline', true)),
    );
  });

  test(
    'a read on a connection the server had closed is asked once more',
    () async {
      var calls = 0;
      final c = clientFor((r) async {
        calls++;
        if (calls == 1) {
          throw http.ClientException(
            'Connection closed before full header was received',
            r.url,
          );
        }
        expect(r.headers['Authorization'], 'Bearer tok');
        return http.Response('{"ok":true}', 200);
      });
      expect(await c.get('/api/x', query: {'a': '1'}), {'ok': true});
      expect(calls, 2);
    },
  );

  test('once only: a server that keeps closing is offline', () async {
    var calls = 0;
    final c = clientFor((r) async {
      calls++;
      throw http.ClientException(
        'Connection closed before full header was received',
        r.url,
      );
    });
    await expectLater(
      c.get('/api/x'),
      throwsA(isA<ApiException>().having((e) => e.offline, 'offline', true)),
    );
    expect(calls, 2);
  });

  test(
    'a write is never sent twice, and no internet is not asked again',
    () async {
      var posts = 0, gets = 0;
      final c = clientFor((r) async {
        if (r.method == 'GET') {
          gets++;
          throw http.ClientException('Failed host lookup', r.url);
        }
        posts++;
        throw http.ClientException(
          'Connection closed before full header was received',
          r.url,
        );
      });
      await expectLater(
        c.post('/api/x', {'a': 1}),
        throwsA(isA<ApiException>()),
      );
      await expectLater(c.get('/api/x'), throwsA(isA<ApiException>()));
      expect(posts, 1);
      expect(gets, 1);
    },
  );

  test('a 401 tells the account', () async {
    var told = false;
    final c = clientFor(
      (_) async => http.Response('{"error":"who"}', 401),
      onUnauthorized: () => told = true,
    );
    await expectLater(c.get('/api/x'), throwsA(isA<ApiException>()));
    expect(told, isTrue);
  });

  test('refused events and a server-ended session are read back', () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"added":2,"total":2,"rejected":[{"index":0,"seq":3,'
          '"eventId":"e","name":"x","reasons":["bad"]}],'
          '"sessionEnded":{"at":1,"reason":"idle"}}',
          200,
        ),
      ),
    );
    final reply = await api.sendEvents('s', const []);
    expect(reply.rejected, ['x: [bad]']);
    expect(reply.ended, 'idle');
  });

  test(
    'arithmetic sums are read from items, as the server worked them',
    () async {
      String? asked;
      final api = HttpApi(
        clientFor((r) async {
          asked = '${r.url.path} ${r.body}';
          return http.Response(
            '{"childId":"c1","purpose":"side_lesson","contentVersion":"0.4.1",'
            '"items":[{"level":"A6","skill":"arith.sub-2d-regroup","op":"sub",'
            '"a":56,"b":19,"answer":37,"text":"56 - 19 = ?"}]}',
            200,
          );
        }),
      );
      final items = await api.arithmetic(
        'c1',
        purpose: 'side_lesson',
        level: 'A6',
      );
      // the server refuses a side lesson's sums without a level (400)
      expect(
        asked,
        '/api/children/c1/arithmetic {"purpose":"side_lesson","level":"A6"}',
      );
      expect(items.single['answer'], 37);
    },
  );

  test('a new session reads the starting check, a re-test and a spaced '
      'check due', () async {
    // POST /api/sessions as the backend answers it (sessions.py)
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"id":"s1","childRef":"ch_abc12345","level":"L4",'
          '"levelSource":"age","startingCheckDue":true,'
          '"retestDue":{"dueAt":1791000000000},'
          '"spacedCheckDue":{"questionType":"cmp.comparison","level":"L3",'
          '"intervalDays":7},"leftProblem":null}',
          200,
        ),
      ),
    );
    final s = await api.startSession(childId: 'c1', isDemo: false);
    expect(s.startingCheckDue, isTrue);
    expect(s.retestDueAt, 1791000000000);
    expect(s.checkLevel, 'L3');
  });

  test('none due: nulls and false', () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"id":"s1","childRef":"ch_abc12345","startingCheckDue":false,'
          '"retestDue":null,"spacedCheckDue":null,"leftProblem":null}',
          200,
        ),
      ),
    );
    final s = await api.startSession(isDemo: false);
    expect(
      (s.startingCheckDue, s.retestDueAt, s.checkLevel, s.todaySuggestion),
      (false, null, null, null),
    );
  });

  test("LES-14: today's suggestion is read; an arithmetic one is Quick "
      'sums', () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"id":"s1","childRef":"ch_abc12345","startingCheckDue":false,'
          '"todaySuggestion":{"skill":"arith.addsub-2d-regroup",'
          '"level":"A6","reason":"regrouping_slips"}}',
          200,
        ),
      ),
    );
    final s = await api.startSession(isDemo: false);
    expect(s.todaySuggestion, (
      skill: 'arith.addsub-2d-regroup',
      level: 'A6',
      reason: 'regrouping_slips',
    ));
    expect(suggestsQuickSums(s.todaySuggestion), isTrue);
    expect(
      suggestsQuickSums((skill: 'cmp.comparison', level: 'L3', reason: 'x')),
      isFalse,
    );
    expect(suggestsQuickSums(null), isFalse);
  });

  test('SES-07: welcomeBack is read; null and absent are none', () async {
    for (final (body, want) in [
      (
        ',"welcomeBack":{"lastLessonAt":1791000000000,"daysAway":3,'
            '"timeZone":"Australia/Sydney","caseWaiting":true}',
        (lastLessonAt: 1791000000000, daysAway: 3, caseWaiting: true),
      ),
      (',"welcomeBack":null', null),
      ('', null),
    ]) {
      final api = HttpApi(
        clientFor(
          (_) async =>
              http.Response('{"id":"s1","childRef":"ch_abc12345"$body}', 200),
        ),
      );
      expect((await api.startSession(isDemo: false)).welcomeBack, want);
    }
  });

  test('SES-01, PAR-05: a new session reads dailyTime and settings', () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"id":"s1","childRef":"ch_abc12345","childId":"c1",'
          '"settings":{"dailyLimitMinutes":20,"dailyLimitIsDefault":false,'
          '"readAloud":false,"readAloudIsDefault":false},'
          '"dailyTime":{"limitMinutes":20,"usedMs":900000,"leftMs":300000,'
          '"capMs":300000,"timesUp":false,"day":"2026-11-18",'
          '"timeZone":"Australia/Sydney"}}',
          200,
        ),
      ),
    );
    final s = await api.startSession(childId: 'c1', isDemo: false);
    expect(s.dailyTime?.capMs, 300000);
    expect(s.dailyTime?.leftMs, 300000);
    expect(s.dailyTime?.timesUp, isFalse);
    expect(s.settings?.childId, 'c1');
    expect(s.settings?.dailyLimitMinutes, 20);
    expect(s.settings?.readAloud, isFalse);
  });

  test("SES-01: an older server's session has no dailyTime", () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response('{"id":"s1","childRef":"ch_abc12345"}', 200),
      ),
    );
    final s = await api.startSession(isDemo: false);
    expect(s.dailyTime, isNull);
    expect(s.settings, isNull);
  });

  test("SES-01: time's up for today (409) says so, with the day", () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"error":"time\'s up for today","timesUp":true,'
          '"dailyTime":{"limitMinutes":20,"usedMs":1200000,"leftMs":0,'
          '"capMs":0,"timesUp":true,"day":"2026-11-18",'
          '"timeZone":"Australia/Sydney"}}',
          409,
        ),
      ),
    );
    final e = await api
        .startSession(childId: 'c1', isDemo: false)
        .then<ApiException?>(
          (_) => null,
          onError: (Object e) => e as ApiException,
        );
    expect(e?.status, 409);
    expect(e?.timesUp, isTrue);
    expect(e?.dailyTime?.leftMs, 0);
    // the other 409 (no child yet) is not time's up
    const noChild = ApiException(
      'add a child',
      status: 409,
      body: {'error': 'add a child before starting a lesson'},
    );
    expect(noChild.timesUp, isFalse);
  });

  test("the starting check's result is sent, and the server's level read "
      'back', () async {
    String? asked;
    final api = HttpApi(
      clientFor((r) async {
        asked = '${r.url.path} ${r.body}';
        return http.Response(
          '{"childId":"c1","questionType":"cmp.comparison","level":"L3",'
          '"levelSource":"starting_check","startingCheckDue":false}',
          200,
        );
      }),
    );
    expect(await api.startingCheck('c1', correct: 2), 'L3');
    expect(asked, '/api/children/c1/starting-check {"correct":2}');
  });

  test("a full log (413) ends the session, it isn't an outage", () async {
    final api = HttpApi(
      clientFor((_) async => http.Response('{"error":"log full"}', 413)),
    );
    final reply = await api.sendEvents('s', const []);
    expect(reply.rejected, isEmpty);
    expect(reply.ended, 'full');
  });

  test('consent withdrawn (403 on events) ends the session as consent, '
      "it isn't an outage", () async {
    final api = HttpApi(
      clientFor(
        (_) async => http.Response('{"error":"consent withdrawn"}', 403),
      ),
    );
    final reply = await api.sendEvents('s', const []);
    expect(reply.rejected, isEmpty);
    expect(reply.ended, 'consent');
  });

  test("resume reads the record's own event shape", () async {
    // as /api/sessions/resumable answered on the dev backend, 29 Oct
    final api = HttpApi(
      clientFor(
        (_) async => http.Response(
          '{"session":{"id":"sess-1","endedAt":null},'
          '"events":[{"seq":0,"at":5,"name":"session_started","detail":"",'
          '"eventId":"e-0","childRef":"ch_abc12345","deviceId":"dv_abc12345",'
          '"appVersion":"0.1.0","payload":{"is_demo":false},"receivedAt":6},'
          '{"seq":1,"at":7,"name":"step_satisfied","detail":"old web event"}],'
          '"resume":{"sameDevice":false,"startedOn":{"label":"Phone A"}}}',
          200,
        ),
      ),
    );
    final open = await api.resumable(childId: 'c1');
    expect(open!.events.single.sessionId, 'sess-1');
    expect(open.events.single.childRef, 'ch_abc12345');
    expect(open.sameDevice, isFalse);
    expect(open.startedOn, 'Phone A');
  });

  test('no unfinished case on the server: nothing to resume', () async {
    final api = HttpApi(
      clientFor(
        (_) async =>
            http.Response('{"session":null,"events":[],"resume":null}', 200),
      ),
    );
    expect(await api.resumable(), isNull);
  });
}
