import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

/// Vibration patterns for the hold-to-unlock locks. Safe on devices without
/// a vibrator and in tests: failures are swallowed.
abstract final class LockHaptics {
  static bool? _hasVibrator;
  static bool _amplitude = false;

  static Future<bool> _ready() async {
    if (kIsWeb) return false;
    if (_hasVibrator != null) return _hasVibrator!;
    try {
      _hasVibrator = await Vibration.hasVibrator();
      _amplitude = await Vibration.hasAmplitudeControl();
    } catch (_) {
      _hasVibrator = false;
    }
    return _hasVibrator!;
  }

  static Future<void> _vibrate({
    int? duration,
    List<int> pattern = const [],
    List<int> intensities = const [],
    int amplitude = -1,
  }) async {
    if (!await _ready()) return;
    try {
      await Vibration.vibrate(
        duration: duration ?? 500,
        pattern: pattern,
        intensities: _amplitude ? intensities : const [],
        amplitude: _amplitude ? amplitude : -1,
      );
    } catch (_) {}
  }

  /// The "loading" feel while the lock is held: light ticks that grow
  /// stronger and closer together over [duration], like the ring filling.
  static Future<void> holdProgress(Duration duration) {
    final total = duration.inMilliseconds;
    final pattern = <int>[0];
    final intensities = <int>[0];
    var elapsed = 0;
    var gap = 160;
    var i = 0;
    while (elapsed < total) {
      final pulse = 14 + i * 2;
      pattern
        ..add(pulse)
        ..add(gap);
      intensities
        ..add(math.min(50 + i * 20, 230))
        ..add(0);
      elapsed += pulse + gap;
      gap = math.max(45, gap - 16);
      i++;
    }
    return _vibrate(pattern: pattern, intensities: intensities);
  }

  /// Let go before the ring closed.
  static Future<void> stop() async {
    if (!await _ready()) return;
    try {
      await Vibration.cancel();
    } catch (_) {}
  }

  /// The ring closed: a firm double knock, distinct from the ticks.
  static Future<void> unlocked() => _vibrate(
    pattern: const [0, 45, 70, 110],
    intensities: const [0, 200, 0, 255],
  );

  /// Locked again: one short, soft click.
  static Future<void> locked() => _vibrate(duration: 30, amplitude: 140);
}
