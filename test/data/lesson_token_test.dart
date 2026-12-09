import 'package:auramath/data/models/lesson_event.dart';
import 'package:auramath/data/repositories/session_repository.dart';
import 'package:auramath/data/services/key_store.dart';
import 'package:auramath/deps.dart';
import 'package:auramath/data/services/fake_api.dart';
import 'package:auramath_engine/auramath_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'helpers.dart';

/// AUR-34: on a paired phone lessons go with the child's device token,
/// even with a grown-up signed in on it, and events name the paired
/// device from pairing on, without a restart.
void main() {
  test("a paired phone's lessons use its device token; a grown-up's "
      'phone, the grown-up\'s', () async {
    final (paired, _) = await testDeps(
      stored: {...pairedChildPhone, 'parentToken': 'parent-token'},
    );
    expect(paired.account.bearer, 'parent-token', reason: 'the record');
    expect(paired.account.lessonBearer, 'device-token');
    final (parent, _) = await testDeps(stored: parentPhone);
    expect(parent.account.lessonBearer, 'parent-token');
  });

  test("a 401 on a lesson with the device token is the phone's removal; "
      'the grown-up stays signed in', () async {
    final (deps, _) = await testDeps(
      stored: {...pairedChildPhone, 'parentToken': 'parent-token'},
    );
    deps.account.lessonUnauthorized();
    expect(deps.account.removed, isTrue);
    expect(deps.account.bearer, 'parent-token');
  });

  test('events name the paired device once paired, no restart', () async {
    final (deps, server) = await testDeps(stored: parentPhone);
    server.on('POST /api/devices/redeem', {
      'token': 'device-token',
      'deviceId': 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee',
    });
    final api = FakeApi();
    final repo = SessionRepository(
      db: await memoryOutbox(),
      api: api,
      identity: testIdentity,
      deviceId: () => deps.account.deviceRef,
    );
    final before = deps.account.deviceRef;
    await repo.open();
    await repo.record('s1', 0, const [
      SpecEvent('session_started', {'launch_source': 'child_opened'}),
    ]);
    await deps.account.redeemPairing('123456', label: 'Mira');
    await repo.record('s1', 1, const [
      SpecEvent('session_ended', {'reason': 'finished'}),
    ]);
    expect(
      [for (final e in api.received) e.deviceId],
      [before, 'dv_aaaaaaaabbbbccccddddeeeeeeeeeeee'],
    );
    expect(api.received.every((LessonEvent e) => e.deviceId != ''), isTrue);
    repo.dispose();
  });

  // 9 Dec: a phone paired to one family, then a grown-up of another family
  // signs in and adds a child. Lessons went with the old family's device
  // token, and the server answered "no such child" for the new child.
  group('a pairing from another family', () {
    const otherFamilysPhone = {
      ...pairedChildPhone,
      'parentToken': 'old-parent-token',
    };
    const thisPhone = '11111111-2222-3333-4444-555555555555';
    Map<String, String> stored(Deps d) => (d.store as MemoryKeyStore).values;

    test('is forgotten when a grown-up of another family signs in, so '
        "lessons go with the grown-up's token", () async {
      final (deps, server) = await testDeps(stored: otherFamilysPhone);
      expect(deps.account.lessonBearer, 'device-token', reason: 'before');
      server.on('POST /api/auth/email-link/verify-code', {'token': 'new'});
      server.on('GET /api/devices', {
        'devices': [
          {'id': 'another-phone', 'label': 'Ava'},
        ],
      });
      await deps.account.verifyEmailCode('a@b.c', '123456');
      expect(deps.account.lessonBearer, 'new');
      expect(stored(deps)['deviceToken'], isNull);
      expect(stored(deps)['deviceId'], isNull);
    });

    test('is forgotten on opening the app when it is already stuck', () async {
      final (deps, server) = await testDeps(stored: otherFamilysPhone);
      server.on('GET /api/devices', {'devices': <Object>[]});
      await deps.account.dropOtherFamilysPairing();
      expect(deps.account.lessonBearer, 'old-parent-token');
    });

    test("is kept when it is this family's own phone", () async {
      final (deps, server) = await testDeps(stored: otherFamilysPhone);
      server.on('GET /api/devices', {
        'devices': [
          {'id': thisPhone, 'label': 'Mira'},
        ],
      });
      await deps.account.dropOtherFamilysPairing();
      expect(deps.account.lessonBearer, 'device-token');
    });

    test('is kept when the list cannot be read (offline, an error)', () async {
      final (deps, server) = await testDeps(stored: otherFamilysPhone);
      server.on('GET /api/devices', {'error': 'down'}, status: 500);
      await deps.account.dropOtherFamilysPairing();
      expect(deps.account.lessonBearer, 'device-token');
      expect(stored(deps)['deviceToken'], 'device-token');
    });
  });
}
