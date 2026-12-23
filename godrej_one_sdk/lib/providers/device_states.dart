import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:godrej_one_sdk/models/space.dart';

/// What every device is doing right now — on or off, how bright, open or
/// shut — for its own page, its room and the 3D home alike, so they always
/// agree.
///
/// Devices are named by [Space.deviceKeyOf]. It lasts until the app is
/// closed: a stand-in until the devices report for themselves. Locks always
/// start locked.
class DeviceStates extends ChangeNotifier {
  /// How long a door lock stays open before it locks itself.
  static const relockAfter = Duration(seconds: 7);

  final Set<String> _off = {};
  final Map<String, double> _brightness = {};

  /// Open locks, with the seconds until each locks itself; `null` for one
  /// that waits to be locked.
  final Map<String, int?> _open = {};
  final Map<String, Timer> _relock = {};

  // ------------------------------------------------- lights, appliances, …

  /// Whether the device is switched on, or a sensor armed.
  bool isOn(String key) => !_off.contains(key);

  void setOn(String key, bool on) {
    if (on ? _off.remove(key) : _off.add(key)) notifyListeners();
  }

  /// A light's brightness, 0 to 1.
  double brightness(String key) => _brightness[key] ?? 0.7;

  void setBrightness(String key, double value) {
    if (value == brightness(key)) return;
    _brightness[key] = value;
    notifyListeners();
  }

  /// A room is on while anything its master switch controls is.
  bool isRoomOn(Space space) => space.switchedKeys.any(isOn);

  void setRoomOn(Space space, bool on) {
    var changed = false;
    for (final key in space.switchedKeys) {
      changed = (on ? _off.remove(key) : _off.add(key)) || changed;
    }
    if (changed) notifyListeners();
  }

  // ------------------------------------------------------------------ locks

  bool isUnlocked(String key) => _open.containsKey(key);

  /// Seconds until the open lock locks itself; `null` when it's locked, or
  /// stays open until it's locked by hand.
  int? secondsLeft(String key) => _open[key];

  /// Opens a lock, which locks itself again [after] this long, wherever in
  /// the app the resident is by then. With `null` it stays open until
  /// [lock].
  void unlock(String key, {Duration? after = relockAfter}) {
    _relock.remove(key)?.cancel();
    _open[key] = after?.inSeconds;
    if (after != null) {
      _relock[key] = Timer.periodic(const Duration(seconds: 1), (_) {
        final left = _open[key]! - 1;
        if (left <= 0) return lock(key);
        _open[key] = left;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void lock(String key) {
    _relock.remove(key)?.cancel();
    if (!_open.containsKey(key)) return;
    _open.remove(key);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final timer in _relock.values) {
      timer.cancel();
    }
    super.dispose();
  }
}
