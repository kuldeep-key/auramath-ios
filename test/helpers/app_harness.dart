import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:auramath/data/models/journey_config.dart';

import 'package:auramath/data/repositories/account_repository.dart';
import 'package:auramath/data/repositories/family_repository.dart';
import 'package:auramath/data/repositories/session_repository.dart';
import 'package:auramath/data/services/fake_api.dart';
import 'package:auramath/data/services/api_client.dart';
import 'package:auramath/data/services/device_lock.dart';
import 'package:auramath/data/services/flags.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/data/services/social_sign_in.dart';
import 'package:auramath/deps.dart';
import 'package:auramath/ui/features/lesson/view_models/sitting.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../ui/features/lesson/fakes.dart';

/// A stand-in backend: `'POST /api/devices/redeem'` → handler. Unknown
/// routes answer 404 like the real one. Every request is kept in [calls].
class FakeServer {
  final Map<String, (int, Object?) Function(Map<String, Object?> body)> routes =
      {};
  final List<(String, Map<String, Object?>)> calls = [];

  /// Every request's full URL, query and all, in order.
  final List<Uri> urls = [];

  void on(String route, Object? json, {int status = 200}) =>
      routes[route] = (_) => (status, json);

  /// Answers [route] with these bytes and headers instead of JSON (a PNG).
  final Map<String, http.Response> raw = {};

  /// Routes that never answer (a server that hangs).
  final Set<String> silent = {};

  /// Routes that answer only once their future is done (a slow network).
  final Map<String, Future<void>> slow = {};

  late final http.Client client = MockClient((req) async {
    final key = '${req.method} ${req.url.path}';
    final body = req.body.isEmpty
        ? <String, Object?>{}
        : jsonDecode(req.body) as Map<String, Object?>;
    calls.add((key, body));
    urls.add(req.url);
    if (silent.contains(key)) return Completer<http.Response>().future;
    if (slow[key] case final wait?) await wait;
    if (raw[key] case final r?) return r;
    final handler = routes[key];
    final (status, json) = handler == null
        ? (404, {'error': 'no route $key'})
        : handler(body);
    return http.Response(json == null ? '' : jsonEncode(json), status);
  });
}

class FakeSocial implements SocialSignIn {
  String? googleToken = 'google-id-token';
  ({String idToken, String nonce})? appleResult = (
    idToken: 'apple-id-token',
    nonce: 'n',
  );

  @override
  Future<({String idToken, String nonce})?> apple() async => appleResult;

  @override
  Future<String?> google({required String serverClientId}) async => googleToken;

  @override
  Future<void> signOut() async {}
}

class FakeDeviceLock implements DeviceLock {
  bool has = true;
  bool passes = true;

  @override
  Future<bool> available() async => has;

  @override
  Future<bool> unlock(String reason) async => passes;
}

/// Everything a screen needs, with nothing real behind it. Call inside
/// `tester.runAsync` (the outbox is SQLite in memory).
Future<(Deps, FakeServer)> testDeps({
  Map<String, String> stored = const {},
  Map<String, Object?> flags = allScreensOn,

  /// The lesson's fake backend, for a test that sets what it answers.
  void Function(FakeApi api)? api,
}) async {
  final server = FakeServer();
  final store = MemoryKeyStore()..values.addAll(stored);
  final account = AccountRepository(
    store: store,
    social: FakeSocial(),
    newId: () => '00000000-0000-0000-0000-000000000001',
  );
  final client = ApiClient(
    baseUrl: 'http://test',
    bearer: () => account.bearer,
    client: server.client,
    onUnauthorized: account.unauthorized,
  );
  account.client = client;
  await account.load();
  final (SessionRepository sessions, outbox, fakeApi) = await memorySessions();
  api?.call(fakeApi);
  return (
    Deps(
      account: account,
      family: FamilyRepository(client),
      client: client,
      sessions: sessions,
      pack: samplePack(),
      voice: FakeVoice(),
      sitting: Sitting(capMs: 30 * 60 * 1000),
      deviceLock: FakeDeviceLock(),
      outbox: outbox,
      store: store,
      flags: Flags(client, store, defaults: flags),
      timeZone: () async => 'Australia/Sydney',
      journey: bundledJourney(),
    ),
    server,
  );
}

/// The journey's settings as the app bundles them (`assets/spec`).
JourneyConfig bundledJourney() {
  String read(String name) => File('assets/spec/$name').readAsStringSync();
  return JourneyConfig.fromYaml(
    tutors: read('tutors.yaml'),
    looks: read('looks.yaml'),
    catalogue: read('catalogue.yaml'),
    rules: read('rules.yaml'),
    journey: read('journey.yaml'),
  );
}

/// Every provisional screen showing: what most tests look at.
const allScreensOn = <String, Object?>{
  'read_aloud': true,
  'read_question_aloud': true,
  'read_aloud_default_on_ages': <int>[],
  'trail': true,
  'mastery_badges': true,
  'three_in_a_row': true,
  'report_delivery': true,
};

/// Stored values for a child's own paired phone with a child chosen.
const pairedChildPhone = {
  'deviceToken': 'device-token',
  'deviceId': '11111111-2222-3333-4444-555555555555',
  'childId': 'child-1',
};

/// Stored values for child-1 with read-aloud turned on by a grown-up
/// (PAR-05): it is off by default since 20 Nov.
const readAloudOnFor1 = {
  'childSettings.child-1':
      '{"childId":"child-1","dailyLimitMinutes":null,'
      '"dailyLimitIsDefault":true,"readAloud":true,'
      '"readAloudIsDefault":false}',
};

/// Stored values for a grown-up's phone, signed in.
const parentPhone = {'parentToken': 'parent-token'};
