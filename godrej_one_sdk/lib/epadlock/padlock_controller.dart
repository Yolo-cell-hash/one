import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:godrej_one_sdk/epadlock/padlock_link.dart';
import 'package:godrej_one_sdk/epadlock/padlock_protocol.dart';

/// The E-Padlock this phone is paired with.
@immutable
class PairedPadlock {
  const PairedPadlock({
    required this.deviceId,
    required this.name,
    required this.model,
    this.simulated = false,
  });

  /// Bluetooth id: a MAC address on Android, a UUID on iOS.
  final String deviceId;
  final String name;

  /// Model tag from the lock's advertisement, e.g. "EPL0001".
  final String model;

  /// A software padlock (demo / tests), not real hardware.
  final bool simulated;

  Map<String, Object?> toJson() => {
    'deviceId': deviceId,
    'name': name,
    'model': model,
    'simulated': simulated,
  };

  factory PairedPadlock.fromJson(Map<String, Object?> json) => PairedPadlock(
    deviceId: json['deviceId']! as String,
    name: json['name']! as String,
    model: json['model'] as String? ?? '',
    simulated: json['simulated'] as bool? ?? false,
  );
}

enum PadlockStatus { offline, connecting, ready }

/// Whether the shackle is shut, as far as the app has heard.
enum ShackleState { unknown, locked, unlocked }

enum EnrollPhase { starting, touching, succeeded, failed }

/// A fingerprint enrollment in progress on the lock.
@immutable
class Enrollment {
  const Enrollment({
    required this.slot,
    required this.label,
    this.phase = EnrollPhase.starting,
    this.touches = 0,
    this.error,
  });

  final int slot;
  final String label;
  final EnrollPhase phase;
  final int touches;
  final String? error;

  bool get admin => slot == adminSlot;
  bool get finished =>
      phase == EnrollPhase.succeeded || phase == EnrollPhase.failed;

  Enrollment copyWith({EnrollPhase? phase, int? touches, String? error}) =>
      Enrollment(
        slot: slot,
        label: label,
        phase: phase ?? this.phase,
        touches: touches ?? this.touches,
        error: error ?? this.error,
      );
}

enum PadlockLogKind { unlocked, locked, rejected, fingerprint, info }

@immutable
class PadlockLogEntry {
  const PadlockLogEntry(this.time, this.kind, this.text);
  final DateTime time;
  final PadlockLogKind kind;
  final String text;
}

/// An action on the lock that didn't work, worded for the user.
class PadlockException implements Exception {
  const PadlockException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Talks to the paired E-Padlock and keeps what the app knows about it.
///
/// The firmware can't be asked for its state — whether an admin is
/// enrolled, which slots hold fingerprints, or whether it's locked — so the
/// app remembers what it has done and heard, and saves it per lock.
class PadlockController extends ChangeNotifier {
  PadlockController({required this.linkFor});

  /// Makes the link for a paired lock: Bluetooth, or simulated.
  final PadlockLink Function(PairedPadlock lock) linkFor;

  static const _pairedKey = 'epadlock.paired';
  static String _stateKey(String id) => 'epadlock.$id.state';

  PairedPadlock? _lock;
  PadlockLink? _link;
  StreamSubscription<String>? _messageSub;
  StreamSubscription<PadlockLinkState>? _stateSub;

  PadlockStatus _status = PadlockStatus.offline;
  ShackleState _shackle = ShackleState.unknown;
  bool _adminEnrolled = false;
  Map<int, String> _users = {};
  Enrollment? _enrollment;
  String? _busy;
  final List<PadlockLogEntry> _log = [];

  final _waiters = <_Waiter>[];

  PairedPadlock? get lock => _lock;
  PadlockStatus get status => _status;
  ShackleState get shackle => _shackle;
  bool get adminEnrolled => _adminEnrolled;

  /// User fingerprints by slot: the name the resident gave each.
  Map<int, String> get users => Map.unmodifiable(_users);
  Enrollment? get enrollment => _enrollment;

  /// What's in progress, e.g. "Unlocking", or null.
  String? get busy => _busy;
  List<PadlockLogEntry> get log => List.unmodifiable(_log);

  bool get isReady => _status == PadlockStatus.ready;

  // ------------------------------------------------------------------ setup

  /// Restores the paired lock and what the app knows about it.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final paired = prefs.getString(_pairedKey);
      if (paired == null) return;
      _lock = PairedPadlock.fromJson((jsonDecode(paired) as Map).cast());
      _restoreState(prefs);
      notifyListeners();
    } catch (error) {
      debugPrint('E-Padlock: nothing restored ($error)');
    }
  }

  void _restoreState(SharedPreferences prefs) {
    final raw = prefs.getString(_stateKey(_lock!.deviceId));
    if (raw == null) return;
    final json = (jsonDecode(raw) as Map).cast<String, Object?>();
    _adminEnrolled = json['admin'] as bool? ?? false;
    _users = {
      for (final e in ((json['users'] as Map?) ?? {}).entries)
        int.parse(e.key as String): e.value as String,
    };
  }

  Future<void> _save() async {
    final lock = _lock;
    if (lock == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pairedKey, jsonEncode(lock.toJson()));
      await prefs.setString(
        _stateKey(lock.deviceId),
        jsonEncode({
          'admin': _adminEnrolled,
          'users': {for (final e in _users.entries) '${e.key}': e.value},
        }),
      );
    } catch (error) {
      debugPrint('E-Padlock: could not save ($error)');
    }
  }

  /// Connects to a lock found in a scan and makes it this phone's padlock.
  Future<void> pair(PairedPadlock lock) async {
    await _detach();
    _lock = lock;
    _adminEnrolled = false;
    _users = {};
    _shackle = ShackleState.unknown;
    _log.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      _restoreState(prefs);
    } catch (_) {}
    await connect();
    await _save();
  }

  /// Forgets the paired lock on this phone. The lock keeps its fingerprints.
  Future<void> forget() async {
    final lock = _lock;
    await _detach();
    _lock = null;
    _adminEnrolled = false;
    _users = {};
    _shackle = ShackleState.unknown;
    _log.clear();
    notifyListeners();
    if (lock == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pairedKey);
      await prefs.remove(_stateKey(lock.deviceId));
    } catch (_) {}
  }

  /// Connects to the paired lock and says hello, which the firmware needs
  /// before it will take any other command.
  Future<void> connect() async {
    final lock = _lock;
    if (lock == null) throw const PadlockException('No padlock paired');
    if (_status == PadlockStatus.connecting) return;
    await _detach();
    final link = linkFor(lock);
    _link = link;
    _messageSub = link.messages.listen(_onMessage);
    _stateSub = link.states.listen(_onLinkState);
    _setStatus(PadlockStatus.connecting);
    try {
      await link.connect();
      final reply = _await<HelloReply>(timeout: const Duration(seconds: 6));
      await link.send(PadlockCommand.hello);
      await reply;
      _setStatus(PadlockStatus.ready);
    } catch (error) {
      await _detach();
      _setStatus(PadlockStatus.offline);
      throw PadlockException(
        error is PadlockLinkException
            ? error.message
            : "Couldn't connect to ${lock.name}",
      );
    }
  }

  Future<void> disconnect() async {
    await _detach();
    _setStatus(PadlockStatus.offline);
  }

  Future<void> _detach() async {
    for (final w in _waiters) {
      if (!w.completer.isCompleted) {
        w.completer.completeError(
          const PadlockException('The padlock disconnected'),
        );
      }
    }
    _waiters.clear();
    await _messageSub?.cancel();
    await _stateSub?.cancel();
    _messageSub = null;
    _stateSub = null;
    final link = _link;
    _link = null;
    if (link != null) await link.dispose();
    if (_enrollment != null && !_enrollment!.finished) {
      _enrollment = _enrollment!.copyWith(
        phase: EnrollPhase.failed,
        error: 'The padlock disconnected',
      );
    }
    _busy = null;
  }

  void _onLinkState(PadlockLinkState state) {
    if (state == PadlockLinkState.disconnected &&
        _status != PadlockStatus.offline) {
      unawaited(_detach());
      _setStatus(PadlockStatus.offline);
    }
  }

  void _setStatus(PadlockStatus status) {
    _status = status;
    notifyListeners();
  }

  // --------------------------------------------------------------- messages

  void _onMessage(String raw) {
    final message = PadlockMessage.parse(raw);
    switch (message) {
      case UnlockedEvent():
        _shackle = ShackleState.unlocked;
        _addLog(PadlockLogKind.unlocked, 'Unlocked');
      case LockedEvent():
        _shackle = ShackleState.locked;
        _addLog(PadlockLogKind.locked, 'Locked');
      case FingerNotMatchedEvent():
        _addLog(PadlockLogKind.rejected, 'Unknown finger tried to unlock');
      case EnrollTouch(:final count):
        final e = _enrollment;
        if (e != null && !e.finished) {
          _enrollment = e.copyWith(phase: EnrollPhase.touching, touches: count);
        }
      default:
        break;
    }
    for (final w in List.of(_waiters)) {
      if (w.matches(message)) {
        _waiters.remove(w);
        if (!w.completer.isCompleted) w.completer.complete(message);
      }
    }
    notifyListeners();
  }

  void _addLog(PadlockLogKind kind, String text) {
    _log.insert(0, PadlockLogEntry(DateTime.now(), kind, text));
    if (_log.length > 50) _log.removeLast();
  }

  /// Waits for the next message of type [T] (or one [also] accepts).
  Future<PadlockMessage> _await<T extends PadlockMessage>({
    required Duration timeout,
    bool Function(PadlockMessage message)? also,
  }) {
    final waiter = _Waiter((m) => m is T || (also?.call(m) ?? false));
    _waiters.add(waiter);
    return waiter.completer.future.timeout(
      timeout,
      onTimeout: () {
        _waiters.remove(waiter);
        throw const PadlockException("The padlock didn't answer");
      },
    );
  }

  Future<T> _run<T>(
    String label,
    Future<T> Function(PadlockLink link) body,
  ) async {
    final link = _link;
    if (link == null || !isReady) {
      throw const PadlockException('Connect to the padlock first');
    }
    if (_busy != null) throw PadlockException('$_busy, please wait');
    _busy = label;
    notifyListeners();
    try {
      return await body(link);
    } finally {
      _busy = null;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- actions

  Future<void> unlock() => _run('Unlocking', (link) async {
    final reply = _await<UnlockedEvent>(
      timeout: const Duration(seconds: 8),
      also: (m) => m is UnauthorizedReply,
    );
    await link.send(PadlockCommand.unlock);
    if (await reply is UnauthorizedReply) {
      throw const PadlockException(
        'The padlock refused. Reconnect and try again',
      );
    }
  });

  /// Enrolls the admin fingerprint. Until one is enrolled the firmware lets
  /// ANY finger open the lock.
  Future<void> enrollAdmin() => _enroll(adminSlot, 'Admin');

  /// Enrolls a user fingerprint under [name], in the first free slot.
  Future<void> enrollUser(String name) async {
    for (var slot = firstUserSlot; slot <= lastUserSlot; slot++) {
      if (_users.containsKey(slot)) continue;
      try {
        await _enroll(slot, name);
        return;
      } on _SlotTaken {
        // Taken on the lock by someone this phone doesn't know about.
        _users[slot] = 'Fingerprint $slot';
        await _save();
      }
    }
    throw const PadlockException('All 99 user slots are in use');
  }

  Future<void> _enroll(int slot, String label) =>
      _run('Adding a fingerprint', (link) async {
        _enrollment = Enrollment(slot: slot, label: label);
        notifyListeners();
        final started = _await<EnrollStarted>(
          timeout: const Duration(seconds: 8),
          also: (m) =>
              m is EnrollStartFailed ||
              m is SlotInUseReply ||
              m is InvalidSlotReply ||
              m is UnauthorizedReply,
        );
        await link.send(
          slot == adminSlot
              ? PadlockCommand.enrollAdmin
              : PadlockCommand.enrollUser(slot),
        );
        final reply = await started.catchError((Object e) {
          _failEnrollment(e.toString());
          throw e;
        });
        switch (reply) {
          case SlotInUseReply():
            _enrollment = null;
            throw _SlotTaken();
          case EnrollStarted():
            _enrollment = _enrollment!.copyWith(phase: EnrollPhase.touching);
            notifyListeners();
          default:
            _failEnrollment(
              reply is UnauthorizedReply
                  ? 'The padlock refused. Reconnect and try again'
                  : "The fingerprint sensor didn't wake up",
            );
            throw PadlockException(_enrollment!.error!);
        }

        // The lock gives up after 30 s with no finger; it says so itself.
        final PadlockMessage result;
        try {
          result = await _await<EnrollSucceeded>(
            timeout: const Duration(seconds: 120),
            also: (m) => m is EnrollFailed,
          );
        } catch (e) {
          _failEnrollment(e.toString());
          rethrow;
        }
        if (result is EnrollSucceeded && result.slot == slot) {
          if (slot == adminSlot) {
            _adminEnrolled = true;
          } else {
            _users[slot] = label;
          }
          _enrollment = _enrollment!.copyWith(
            phase: EnrollPhase.succeeded,
            touches: enrollTouches,
          );
          _addLog(PadlockLogKind.fingerprint, '$label fingerprint added');
          await _save();
          notifyListeners();
          return;
        }
        _failEnrollment(
          "The fingerprint wasn't saved. Try again, holding your finger "
          'flat on the sensor',
        );
        throw PadlockException(_enrollment!.error!);
      });

  void _failEnrollment(String error) {
    final e = _enrollment;
    if (e == null) return;
    _enrollment = e.copyWith(phase: EnrollPhase.failed, error: error);
    notifyListeners();
  }

  void clearEnrollment() {
    if (_enrollment?.finished ?? false) {
      _enrollment = null;
      notifyListeners();
    }
  }

  Future<void> deleteUser(int slot) => _run('Removing a fingerprint', (
    link,
  ) async {
    final reply = _await<UserDeleted>(
      timeout: const Duration(seconds: 8),
      also: (m) =>
          m is DeleteFailed || m is InvalidSlotReply || m is UnauthorizedReply,
    );
    await link.send(PadlockCommand.deleteUser(slot));
    final result = await reply;
    if (result is! UserDeleted) {
      throw const PadlockException("The fingerprint couldn't be removed");
    }
    final name = _users.remove(slot);
    _addLog(PadlockLogKind.fingerprint, '${name ?? 'A'} fingerprint removed');
    await _save();
  });

  /// Removes every user fingerprint (not the admin's). The lock deletes the
  /// slots one by one, which takes up to about 20 seconds.
  Future<void> deleteAllUsers() =>
      _run('Removing all fingerprints', (link) async {
        final reply = _await<AllUsersDeleted>(
          timeout: const Duration(seconds: 45),
          also: (m) => m is DeleteFailed || m is UnauthorizedReply,
        );
        await link.send(PadlockCommand.deleteAllUsers);
        if (await reply is! AllUsersDeleted) {
          throw const PadlockException("The fingerprints couldn't be removed");
        }
        _users.clear();
        _addLog(PadlockLogKind.fingerprint, 'All user fingerprints removed');
        await _save();
      });

  /// Removes the admin fingerprint. The lock then opens for ANY finger
  /// until a new admin is enrolled.
  Future<void> deleteAdmin() => _run('Removing the admin fingerprint', (
    link,
  ) async {
    final reply = _await<AdminDeleted>(
      timeout: const Duration(seconds: 8),
      also: (m) => m is DeleteFailed || m is UnauthorizedReply,
    );
    await link.send(PadlockCommand.deleteAdmin);
    if (await reply is! AdminDeleted) {
      throw const PadlockException("The admin fingerprint couldn't be removed");
    }
    _adminEnrolled = false;
    _addLog(PadlockLogKind.fingerprint, 'Admin fingerprint removed');
    await _save();
  });

  @override
  void dispose() {
    unawaited(_detach());
    super.dispose();
  }
}

class _Waiter {
  _Waiter(this.matches);
  final bool Function(PadlockMessage message) matches;
  final completer = Completer<PadlockMessage>();
}

class _SlotTaken implements Exception {}
