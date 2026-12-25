import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/service/lock_haptics.dart';

const _brand = Color(0xFF810055);
const _green = Color(0xFF8DFC63);

const _holdDuration = Duration(milliseconds: 1200);

/// A device page's round unlock button, which breathes soft waves while it
/// waits in its green ring. Press and hold: the button sinks a little, the
/// ring clears and sweeps round again, thicker, and the phone ticks harder
/// and faster; let go early and it rewinds. When the ring closes it knocks
/// twice, ripples and springs open. It snaps locked again with a click when
/// [secondsLeft] runs out.
class RoundHoldToUnlock extends StatefulWidget {
  const RoundHoldToUnlock({
    super.key,
    this.target,
    this.size = 129,
    required this.secondsLeft,
    required this.onUnlocked,
  });

  /// What gets unlocked, for the hint — "main door"; the hint does without
  /// when it's `null`.
  final String? target;
  final double size;

  /// While it's open, the seconds until it locks again; `null` when locked.
  final int? secondsLeft;

  /// The hold was completed: [secondsLeft] should start counting.
  final VoidCallback onUnlocked;

  @override
  State<RoundHoldToUnlock> createState() => _RoundHoldToUnlockState();
}

class _RoundHoldToUnlockState extends State<RoundHoldToUnlock>
    with TickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: _holdDuration,
  )..addStatusListener(_onHoldStatus);

  /// The waves breathing out from the rim.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  /// The ripple when it unlocks or locks.
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  bool get _unlocked => widget.secondsLeft != null;

  String get _hint => switch (widget.target) {
    final target? => 'Press and hold to unlock the $target',
    null => 'Press and hold to unlock',
  };

  @override
  void didUpdateWidget(RoundHoldToUnlock old) {
    super.didUpdateWidget(old);
    final wasUnlocked = old.secondsLeft != null;
    if (_unlocked == wasUnlocked) return;
    if (!_unlocked) {
      // Snaps shut at once: the ring clears, a click and a ripple. Silent
      // behind another page, which has a button of its own.
      if (TickerMode.valuesOf(context).enabled) LockHaptics.locked();
      _hold.value = 0;
    }
    _burst.forward(from: 0);
  }

  @override
  void dispose() {
    if (_hold.isAnimating) LockHaptics.stop();
    _hold.dispose();
    _idle.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    if (_unlocked) return;
    // Ticks ramp up over whatever is left of the hold.
    LockHaptics.holdProgress(_hold.duration! * (1 - _hold.value));
    _hold.forward();
  }

  void _rewind() {
    if (_unlocked) {
      // The finger that unlocked it lifts: the button rises again, and the
      // waves come back while it stays open.
      _hold.animateBack(0, duration: const Duration(milliseconds: 400));
      return;
    }
    LockHaptics.stop();
    _hold.animateBack(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _unlocked) return;
    LockHaptics.unlocked();
    widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: _unlocked
              ? 'Unlocked, locks again in ${widget.secondsLeft} seconds'
              : _hint,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerUp: (_) => _rewind(),
            onPointerCancel: (_) => _rewind(),
            child: SizedBox.square(
              dimension: s,
              child: AnimatedBuilder(
                animation: Listenable.merge([_hold, _idle, _burst]),
                builder: (context, _) {
                  final hold = Curves.easeOut.transform(_hold.value);
                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Two soft waves breathing out from the rim; they
                      // settle while the button is held.
                      for (final offset in const [0.0, 0.5])
                        _Wave(
                          size: s,
                          t: (_idle.value + offset) % 1,
                          strength: (_unlocked ? 0.45 : 0.32) * (1 - hold),
                        ),
                      if (_burst.isAnimating)
                        _Wave(
                          size: s,
                          t: Curves.easeOut.transform(_burst.value),
                          strength: 0.8,
                          reach: 0.6,
                          stroke: 3,
                        ),
                      Transform.scale(
                        scale: 1 - 0.05 * hold,
                        child: _Face(
                          size: s,
                          progress: _unlocked ? 1 : hold,
                          unlocked: _unlocked,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            _unlocked
                ? 'Unlocked · Locks again in ${widget.secondsLeft}s'
                : _hint,
            key: ValueKey(widget.secondsLeft),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
              fontSize: 14.5,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
            ),
          ),
        ),
      ],
    );
  }
}

/// The button: a frosted disc inside its ring, with a fine white circle on
/// it like a pressed edge, and the padlock, which springs open.
class _Face extends StatelessWidget {
  const _Face({
    required this.size,
    required this.progress,
    required this.unlocked,
  });

  final double size;
  final double progress;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        foregroundPainter: _RingPainter(progress: progress, glow: unlocked),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: ColoredBox(
              color: const Color(0xD6F8F8F8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: size * 0.85,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (child, animation) => RotationTransition(
                      turns: Tween(begin: -0.12, end: 0.0).animate(animation),
                      child: ScaleTransition(scale: animation, child: child),
                    ),
                    child: Icon(
                      unlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                      key: ValueKey(unlocked),
                      color: _brand,
                      size: size * 0.26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A ring growing out from the button and fading as [t] runs to 1.
class _Wave extends StatelessWidget {
  const _Wave({
    required this.size,
    required this.t,
    required this.strength,
    this.reach = 0.32,
    this.stroke = 2,
  });

  final double size;
  final double t;
  final double strength;
  final double reach;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    if (strength <= 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: Transform.scale(
        scale: 1 + reach * t,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _green.withValues(alpha: strength * (1 - t)),
              width: stroke,
            ),
          ),
        ),
      ),
    );
  }
}

/// A fine green ring, which gives way to a white track while the button is
/// held, with a thicker one drawn over [progress] of it, clockwise from the
/// top; with [glow], a soft green halo.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.glow});

  final double progress;
  final bool glow;

  static const _rest = 3.0;
  static const _held = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _rest
      ..color = Color.lerp(
        _green,
        Colors.white.withValues(alpha: 0.55),
        glow ? 0 : (progress * 12).clamp(0, 1),
      )!;
    canvas.drawOval(outer.deflate(_rest / 2), paint);
    if (glow) {
      canvas.drawOval(
        outer.deflate(_held / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _held + 6
          ..color = _green.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    if (progress <= 0) return;
    canvas.drawArc(
      outer.deflate(_held / 2),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint
        ..strokeWidth = _held
        ..strokeCap = StrokeCap.round
        ..color = _green,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.glow != glow;
}
