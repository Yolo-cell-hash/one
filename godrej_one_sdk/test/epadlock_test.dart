import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/epadlock/padlock_protocol.dart';
import 'package:godrej_one_sdk/epadlock/simulated_padlock_link.dart';

const _lock = PairedPadlock(
  deviceId: 'AA:BB:CC:DD:EE:FF',
  name: 'E-Padlock',
  model: 'EPL0001',
  simulated: true,
);

void main() {
  group('protocol', () {
    test('parses every firmware reply', () {
      expect(PadlockMessage.parse('hello'), isA<HelloReply>());
      expect(PadlockMessage.parse('unlocked'), isA<UnlockedEvent>());
      expect(PadlockMessage.parse('locked'), isA<LockedEvent>());
      expect(
        PadlockMessage.parse('fp_not_matched'),
        isA<FingerNotMatchedEvent>(),
      );
      expect(
        PadlockMessage.parse('error_unauthorized_access'),
        isA<UnauthorizedReply>(),
      );
      expect(
        (PadlockMessage.parse('fp_mode_entered') as EnrollStarted).admin,
        isTrue,
      );
      expect(
        (PadlockMessage.parse('user_mode_entered') as EnrollStarted).admin,
        isFalse,
      );
      expect(PadlockMessage.parse('fp_mode_failed'), isA<EnrollStartFailed>());
      expect((PadlockMessage.parse('fp_touch_2_done') as EnrollTouch).count, 2);
      expect(
        (PadlockMessage.parse('fp_enroll_success_007') as EnrollSucceeded).slot,
        7,
      );
      expect(PadlockMessage.parse('fp_enrol_failed'), isA<EnrollFailed>());
      expect(PadlockMessage.parse('invalid_user_id'), isA<InvalidSlotReply>());
      expect(PadlockMessage.parse('user_id_in_use'), isA<SlotInUseReply>());
      expect(PadlockMessage.parse('fp_delete_success'), isA<AdminDeleted>());
      expect(PadlockMessage.parse('fp_delete_failed'), isA<DeleteFailed>());
      expect(
        PadlockMessage.parse('deleting_all_users...'),
        isA<DeletingAllUsers>(),
      );
      expect(PadlockMessage.parse('all_users_deleted'), isA<AllUsersDeleted>());
      expect(
        (PadlockMessage.parse('user_deleted_042') as UserDeleted).slot,
        42,
      );
      expect(PadlockMessage.parse('surprise'), isA<UnknownMessage>());
    });

    test('builds commands within the firmware buffer', () {
      expect(PadlockCommand.enrollUser(2), 'user_fp_add_2');
      expect(PadlockCommand.deleteUser(100), 'user_fp_delete_100');
      for (final c in [
        PadlockCommand.deleteAllUsers,
        PadlockCommand.enrollUser(100),
        PadlockCommand.deleteUser(100),
      ]) {
        expect(c.length, lessThanOrEqualTo(PadlockCommand.maxLength));
      }
    });

    test('recognises the padlock advertisement', () {
      final ad = Uint8List.fromList([0xFF, 0xFF, ...'EPL0001'.codeUnits]);
      expect(PadlockAdvertisement.modelTag(ad), 'EPL0001');
      expect(
        PadlockAdvertisement.modelTag(
          Uint8List.fromList([0x4C, 0x00, ...'EPL0001'.codeUnits]),
        ),
        isNull,
      );
      expect(
        PadlockAdvertisement.modelTag(
          Uint8List.fromList([0xFF, 0xFF, ...'ABC'.codeUnits]),
        ),
        isNull,
      );
    });
  });

  group('controller with a simulated padlock', () {
    late SimulatedPadlockLink link;
    late PadlockController padlock;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      link = SimulatedPadlockLink(replyDelay: const Duration(milliseconds: 5));
      padlock = PadlockController(linkFor: (_) => link);
      await padlock.pair(_lock);
    });

    tearDown(() => padlock.dispose());

    test('pairs: connects and completes the hello handshake', () {
      expect(padlock.isReady, isTrue);
      expect(padlock.lock?.model, 'EPL0001');
    });

    test('unlocks, and hears the shackle close', () async {
      await padlock.unlock();
      expect(padlock.shackle, ShackleState.unlocked);
      link.closeShackle();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(padlock.shackle, ShackleState.locked);
      expect(padlock.log.first.kind, PadlockLogKind.locked);
    });

    test('enrolls the admin over three touches', () async {
      final done = padlock.enrollAdmin();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(padlock.enrollment?.phase, EnrollPhase.touching);
      for (var i = 1; i <= 3; i++) {
        link.touch();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (i < 3) expect(padlock.enrollment?.touches, i);
      }
      await done;
      expect(padlock.adminEnrolled, isTrue);
      expect(padlock.enrollment?.phase, EnrollPhase.succeeded);
      expect(link.adminExists, isTrue);
    });

    test(
      'enrolls users into free slots, skipping ones taken on the lock',
      () async {
        link.userSlots.add(2); // enrolled from another phone
        final done = padlock.enrollUser('Riya');
        await Future<void>.delayed(const Duration(milliseconds: 60));
        for (var i = 0; i < 3; i++) {
          link.touch();
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        await done;
        expect(padlock.users[3], 'Riya');
        expect(padlock.users[2], 'Fingerprint 2');
        expect(link.userSlots, containsAll([2, 3]));
      },
    );

    test('a wrong finger is logged once an admin exists', () async {
      link.adminExists = true;
      link.touch(known: false);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(padlock.log.first.kind, PadlockLogKind.rejected);
    });

    test('removes a user, all users and the admin', () async {
      link
        ..adminExists = true
        ..userSlots.addAll([2, 3]);
      final enroll = padlock.enrollUser('Jason');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      for (var i = 0; i < 3; i++) {
        link.touch();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await enroll;
      final slot = padlock.users.entries
          .firstWhere((e) => e.value == 'Jason')
          .key;

      await padlock.deleteUser(slot);
      expect(padlock.users.containsKey(slot), isFalse);
      expect(link.userSlots.contains(slot), isFalse);

      await padlock.deleteAllUsers();
      expect(padlock.users, isEmpty);
      expect(link.userSlots, isEmpty);

      await padlock.deleteAdmin();
      expect(padlock.adminEnrolled, isFalse);
      expect(link.adminExists, isFalse);
    });

    test('remembers fingerprints across restarts', () async {
      final done = padlock.enrollAdmin();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      for (var i = 0; i < 3; i++) {
        link.touch();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await done;

      final again = PadlockController(linkFor: (_) => link);
      await again.load();
      expect(again.lock?.deviceId, _lock.deviceId);
      expect(again.adminEnrolled, isTrue);
      again.dispose();
    });

    test('goes offline when the lock drops the connection', () async {
      link.dropConnection();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(padlock.status, PadlockStatus.offline);
      await expectLater(padlock.unlock(), throwsA(isA<PadlockException>()));
    });

    test('commands before the handshake are refused, as on the lock', () async {
      final raw = SimulatedPadlockLink(replyDelay: Duration.zero);
      final replies = <String>[];
      raw.messages.listen(replies.add);
      await raw.connect();
      await raw.send(PadlockCommand.unlock);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(replies, ['error_unauthorized_access']);
      await raw.dispose();
    });
  });
}
