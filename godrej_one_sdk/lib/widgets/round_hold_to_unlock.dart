import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _brand = Color(0xFF810055);
const _green = Color(0xFF8DFC63);

const _holdDuration = Duration(milliseconds: 1200);

/// A device page's round unlock button: press and hold while the green ring
/// closes round it. Let go early and it resets. Once unlocked it counts down
/// and locks again by itself after [relockAfter], as the lock does.
class RoundHoldToUnlock extends StatefulWidget {
  const RoundHoldToUnlock({
    super.key,
    required this.target,
    this.size = 140,
    this.relockAfter = const Duration(seconds: 7),
    this.onUnlocked,
    this.onLocked,
  });

  /// What gets unlocked, for the hint — "main door".
  final String target;
  final double size;
  final Duration relockAfter;
  final VoidCallback? onUnlocked;
  final VoidCallback? onLocked;

  @override
  State<RoundHoldToUnlock> createState() => _RoundHoldToUnlockState();
}

class _RoundHoldToUnlockState extends State<RoundHoldToUnlock>
    with TickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: _holdDuration,
  )..addStatusListener(_onHoldStatus);

  /// Runs down from 1 while unlocked: the ring empties as relocking nears.
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: widget.relockAfter,
  )..addStatusListener(_onCountdownStatus);

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    reverseDuration: const Duration(milliseconds: 220),
  );

  bool _unlocked = false;
  int _secondsLeft = 0;
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    _hold.dispose();
    _countdown.dispose();
    _press.dispose();
    super.dispose();
  }

  void _start() {
    if (_unlocked) return;
    HapticFeedback.selectionClick();
    _press.forward();
    _hold.forward();
  }

  void _cancel() {
    _press.reverse();
    if (_unlocked) return;
    _hold.animateBack(0, duration: const Duration(milliseconds: 250));
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _unlocked) return;
    HapticFeedback.heavyImpact();
    _press.reverse();
    setState(() {
      _unlocked = true;
      _secondsLeft = widget.relockAfter.inSeconds;
    });
    widget.onUnlocked?.call();
    _countdown.reverse(from: 1);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft = math.max(0, _secondsLeft - 1));
    });
  }

  void _onCountdownStatus(AnimationStatus status) {
    if (status != AnimationStatus.dismissed || !_unlocked) return;
    _ticker?.cancel();
    HapticFeedback.mediumImpact();
    setState(() => _unlocked = false);
    _hold.value = 0;
    widget.onLocked?.call();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: _unlocked
              ? 'Unlocked, locks again in $_secondsLeft seconds'
              : 'Press and hold to unlock the ${widget.target}',
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => _start(),
            onPointerUp: (_) => _cancel(),
            onPointerCancel: (_) => _cancel(),
            child: AnimatedBuilder(
              animation: Listenable.merge([_hold, _countdown, _press]),
              builder: (context, _) {
                final ring = _unlocked ? _countdown.value : _hold.value;
                return Transform.scale(
                  scale: 1 - 0.04 * _press.value,
                  child: SizedBox.square(
                    dimension: size,
                    child: CustomPaint(
                      painter: _RingPainter(
                        progress: ring,
                        glow: _unlocked ? 1 : 0,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(size * 0.075),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              center: Alignment(-0.3, -0.4),
                              radius: 1.1,
                              colors: [Color(0xFFFDFDFD), Color(0xFFEDEBEC)],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder: (child, animation) =>
                                  ScaleTransition(
                                    scale: animation,
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    ),
                                  ),
                              child: Icon(
                                _unlocked
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_rounded,
                                key: ValueKey(_unlocked),
                                color: _brand,
                                size: size * 0.27,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            _unlocked
                ? 'Unlocked · Locks again in ${_secondsLeft}s'
                : 'Press and hold to unlock the ${widget.target}',
            key: ValueKey(_unlocked ? _secondsLeft : -1),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
              fontSize: 14,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
            ),
          ),
        ),
      ],
    );
  }
}

/// A faint white track with the green ring drawn over [progress] of it,
/// clockwise from the top, and a soft green glow as it fills.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.glow});

  final double progress;
  final double glow;

  static const _stroke = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2 + 1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;

    canvas.drawOval(rect, paint..color = Colors.white.withValues(alpha: 0.55));
    if (glow > 0) {
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke + 6
          ..color = _green.withValues(alpha: 0.35 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint
        ..strokeCap = StrokeCap.round
        ..color = _green,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.glow != glow;
}
