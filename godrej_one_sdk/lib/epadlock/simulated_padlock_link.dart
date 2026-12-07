import 'dart:async';

import 'package:godrej_one_sdk/epadlock/padlock_link.dart';
import 'package:godrej_one_sdk/epadlock/padlock_protocol.dart';

/// An E-Padlock in software, answering exactly as the "PwrDone1" firmware
/// does: the same commands, replies, checks and quirks. For tests, and for
/// trying the app without the hardware.
///
/// Fingers and the shackle are driven from outside with [touch],
/// [closeShackle] and [openShackle]. With [autoTouch] on, an enrollment
/// gets its three touches by itself, a second apart.
class SimulatedPadlockLink implements PadlockLink {
  SimulatedPadlockLink({
    this.autoTouch = false,
    this.replyDelay = const Duration(milliseconds: 120),
  });

  final bool autoTouch;
  final Duration replyDelay;

  final _messages = StreamController<String>.broadcast();
  final _states = StreamController<PadlockLinkState>.broadcast();

  bool _connected = false;
  bool _authorized = false;

  /// What the lock itself remembers (its NVM).
  bool adminExists = false;
  final userSlots = <int>{};
  bool shackleClosed = true;

  int? _enrollSlot;
  int _touches = 0;
  Timer? _enrollIdle;
  Timer? _autoTouch;

  bool get enrolling => _enrollSlot != null;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Stream<PadlockLinkState> get states => _states.stream;

  @override
  Future<void> connect() async {
    _states.add(PadlockLinkState.connecting);
    await Future<void>.delayed(replyDelay * 3);
    _connected = true;
    _states.add(PadlockLinkState.connected);
  }

  void _notify(String text) {
    if (!_connected) return;
    Future<void>.delayed(replyDelay, () {
      if (_connected && !_messages.isClosed) _messages.add(text);
    });
  }

  @override
  Future<void> send(String command) async {
    if (!_connected) {
      throw const PadlockLinkException('The padlock is not connected');
    }
    if (command == PadlockCommand.hello) {
      _authorized = true;
      _notify('hello');
      return;
    }
    if (!_authorized) {
      _notify('error_unauthorized_access');
      return;
    }
    switch (command) {
      case PadlockCommand.unlock:
        shackleClosed = false;
        _notify('unlocked');
      case PadlockCommand.enrollAdmin:
        _startEnroll(adminSlot, 'fp_mode_entered');
      case PadlockCommand.deleteAdmin:
        adminExists = false;
        _endEnroll();
        _notify('fp_delete_success');
      case PadlockCommand.deleteAllUsers:
        _notify('deleting_all_users...');
        userSlots.clear();
        Future<void>.delayed(
          replyDelay * 4,
          () => _notify('all_users_deleted'),
        );
      default:
        if (command.startsWith('user_fp_add_')) {
          final slot = int.tryParse(command.substring(12)) ?? 0;
          if (slot < firstUserSlot || slot > lastUserSlot) {
            _notify('invalid_user_id');
          } else if (userSlots.contains(slot)) {
            _notify('user_id_in_use');
          } else {
            _startEnroll(slot, 'user_mode_entered');
          }
        } else if (command.startsWith('user_fp_delete_')) {
          final slot = int.tryParse(command.substring(15)) ?? 0;
          if (slot < firstUserSlot || slot > lastUserSlot) {
            _notify('invalid_user_id');
          } else {
            userSlots.remove(slot);
            _notify('user_deleted_${slot.toString().padLeft(3, '0')}');
          }
        }
    }
  }

  void _startEnroll(int slot, String reply) {
    _enrollSlot = slot;
    _touches = 0;
    _notify(reply);
    _restartIdle();
    if (autoTouch) {
      _autoTouch?.cancel();
      _autoTouch = Timer.periodic(const Duration(seconds: 1), (_) => touch());
    }
  }

  void _restartIdle() {
    _enrollIdle?.cancel();
    _enrollIdle = Timer(const Duration(seconds: 30), () {
      _endEnroll();
      _notify('fp_enrol_failed');
    });
  }

  void _endEnroll() {
    _enrollSlot = null;
    _touches = 0;
    _enrollIdle?.cancel();
    _autoTouch?.cancel();
  }

  /// A finger on the sensor: an enrollment capture while enrolling,
  /// otherwise an unlock attempt.
  void touch({bool known = true}) {
    final slot = _enrollSlot;
    if (slot != null) {
      _restartIdle();
      _touches++;
      _notify('fp_touch_${_touches}_done');
      if (_touches >= enrollTouches) {
        if (slot == adminSlot) {
          adminExists = true;
        } else {
          userSlots.add(slot);
        }
        _endEnroll();
        _notify('fp_enroll_success_${slot.toString().padLeft(3, '0')}');
      }
      return;
    }
    // With no admin enrolled, any finger opens the lock.
    if (!adminExists || known) {
      if (shackleClosed) {
        shackleClosed = false;
        _notify('unlocked');
      }
    } else {
      _notify('fp_not_matched');
    }
  }

  /// The shackle pushed home: the lock re-locks and says so.
  void closeShackle() {
    shackleClosed = true;
    _notify('locked');
  }

  void openShackle() => shackleClosed = false;

  /// The lock went out of range.
  void dropConnection() {
    _connected = false;
    _authorized = false;
    _states.add(PadlockLinkState.disconnected);
  }

  @override
  Future<void> disconnect() async {
    if (!_connected) return;
    dropConnection();
  }

  @override
  Future<void> dispose() async {
    _endEnroll();
    _connected = false;
    await _messages.close();
    await _states.close();
  }
}
