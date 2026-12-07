import 'dart:convert';
import 'dart:typed_data';

/// The Godrej E-Padlock's Bluetooth protocol, as implemented by its
/// firmware ("PwrDone1"): plain ASCII commands written to one command
/// characteristic, and plain ASCII replies and events notified back on it.
///
/// Every exact string here comes from the firmware; the lock compares them
/// byte for byte, so they must not be "tidied" (note `fp_enrol_failed`).
abstract final class PadlockCommand {
  /// Handshake. Unlocks every other command for this connection.
  static const hello = 'hi';

  /// Drives the motor to the unlocked position.
  static const unlock = 'unlock';

  /// Starts enrolling the admin fingerprint (always slot [adminSlot]).
  static const enrollAdmin = 'admin_fp_add';

  /// Starts enrolling a user fingerprint into [slot] (2 to 100).
  static String enrollUser(int slot) => 'user_fp_add_$slot';

  static const deleteAdmin = 'admin_fp_delete';
  static const deleteAllUsers = 'user_fp_delete_all';
  static String deleteUser(int slot) => 'user_fp_delete_$slot';

  /// The firmware copies a command into a 32-byte buffer; keep well under.
  static const maxLength = 31;
}

/// Fingerprint slots on the lock's sensor.
const adminSlot = 1;
const firstUserSlot = 2;
const lastUserSlot = 100;

/// Touches the sensor needs to enroll one fingerprint.
const enrollTouches = 3;

/// A reply or event notified by the lock.
sealed class PadlockMessage {
  const PadlockMessage();

  /// Parses one notification. Unrecognised text becomes [UnknownMessage].
  static PadlockMessage parse(String raw) {
    final text = raw.trim();
    switch (text) {
      case 'hello':
        return const HelloReply();
      case 'unlocked':
        return const UnlockedEvent();
      case 'locked':
        return const LockedEvent();
      case 'fp_not_matched':
        return const FingerNotMatchedEvent();
      case 'error_unauthorized_access':
        return const UnauthorizedReply();
      case 'fp_mode_entered':
        return const EnrollStarted(admin: true);
      case 'user_mode_entered':
        return const EnrollStarted(admin: false);
      case 'fp_mode_failed':
        return const EnrollStartFailed();
      case 'fp_enrol_failed':
        return const EnrollFailed();
      case 'invalid_user_id':
        return const InvalidSlotReply();
      case 'user_id_in_use':
        return const SlotInUseReply();
      case 'fp_delete_success':
        return const AdminDeleted();
      case 'fp_delete_failed':
        return const DeleteFailed();
      case 'deleting_all_users...':
        return const DeletingAllUsers();
      case 'all_users_deleted':
        return const AllUsersDeleted();
    }
    final touch = RegExp(r'^fp_touch_(\d+)_done$').firstMatch(text);
    if (touch != null) return EnrollTouch(int.parse(touch.group(1)!));
    final enrolled = RegExp(r'^fp_enroll_success_(\d+)$').firstMatch(text);
    if (enrolled != null) return EnrollSucceeded(int.parse(enrolled.group(1)!));
    final deleted = RegExp(r'^user_deleted_(\d+)$').firstMatch(text);
    if (deleted != null) return UserDeleted(int.parse(deleted.group(1)!));
    return UnknownMessage(text);
  }
}

class HelloReply extends PadlockMessage {
  const HelloReply();
}

/// The lock opened — by fingerprint, or in reply to [PadlockCommand.unlock].
class UnlockedEvent extends PadlockMessage {
  const UnlockedEvent();
}

/// The shackle was pushed home and the lock re-locked.
class LockedEvent extends PadlockMessage {
  const LockedEvent();
}

/// Someone tried a finger the lock doesn't know.
class FingerNotMatchedEvent extends PadlockMessage {
  const FingerNotMatchedEvent();
}

/// A command was sent before the [PadlockCommand.hello] handshake.
class UnauthorizedReply extends PadlockMessage {
  const UnauthorizedReply();
}

class EnrollStarted extends PadlockMessage {
  const EnrollStarted({required this.admin});
  final bool admin;
}

/// The sensor couldn't be woken for enrollment.
class EnrollStartFailed extends PadlockMessage {
  const EnrollStartFailed();
}

/// One of the [enrollTouches] captures was taken.
class EnrollTouch extends PadlockMessage {
  const EnrollTouch(this.count);
  final int count;
}

class EnrollSucceeded extends PadlockMessage {
  const EnrollSucceeded(this.slot);
  final int slot;
}

/// Enrollment failed: the sensor rejected the prints, or no finger came for
/// 30 seconds.
class EnrollFailed extends PadlockMessage {
  const EnrollFailed();
}

class InvalidSlotReply extends PadlockMessage {
  const InvalidSlotReply();
}

class SlotInUseReply extends PadlockMessage {
  const SlotInUseReply();
}

class AdminDeleted extends PadlockMessage {
  const AdminDeleted();
}

class DeleteFailed extends PadlockMessage {
  const DeleteFailed();
}

class DeletingAllUsers extends PadlockMessage {
  const DeletingAllUsers();
}

class AllUsersDeleted extends PadlockMessage {
  const AllUsersDeleted();
}

class UserDeleted extends PadlockMessage {
  const UserDeleted(this.slot);
  final int slot;
}

class UnknownMessage extends PadlockMessage {
  const UnknownMessage(this.text);
  final String text;
}

/// What an E-Padlock puts in its scan response: Bluetooth SIG company id
/// 0xFFFF (the "test" id) followed by an ASCII model tag such as "EPL0001".
abstract final class PadlockAdvertisement {
  static const companyId = 0xFFFF;
  static const tagPrefix = 'EPL';

  /// The model tag if [manufacturerData] is an E-Padlock's, else null.
  /// The first two bytes are the company id, little-endian.
  static String? modelTag(Uint8List manufacturerData) {
    if (manufacturerData.length < 2 + tagPrefix.length) return null;
    final company = manufacturerData[0] | (manufacturerData[1] << 8);
    if (company != companyId) return null;
    final tag = latin1.decode(manufacturerData.sublist(2), allowInvalid: true);
    return tag.startsWith(tagPrefix) ? tag : null;
  }
}
