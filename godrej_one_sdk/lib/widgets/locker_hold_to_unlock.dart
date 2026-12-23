import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/service/lock_haptics.dart';

const _brand = Color(0xFF810055);
const _active = Color(0xFF8DFC63);
const _alert = Color(0xFFFF3B30);

/// A locker's big round button. Press and hold: a ring sweeps round the
/// rim, the button sinks a little and the phone ticks faster; let go early
/// and it rewinds. When the ring closes the rim turns red, the padlock
/// springs open and a ripple goes out. Tap it again to lock: it stays open
/// until then.
class LockerHoldToUnlock extends StatefulWidget {
  const LockerHoldToUnlock({
    super.key,
    this.size = 128,
    required this.unlocked,
    required this.onUnlocked,
    required this.onLocked,
  });

  final double size;

  final bool unlocked;

  /// The hold was completed, or the open locker tapped: [unlocked] should
  /// follow.
  final VoidCallback onUnlocked;
  final VoidCallback onLocked;

  @override
  State<LockerHoldToUnlock> createState() => _LockerHoldToUnlockState();
}

class _LockerHoldToUnlockState extends State<LockerHoldToUnlock>
    with TickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..addStatusListener(_onHoldStatus);

  /// The waves breathing out from the rim.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  /// The ripple when it opens or locks.
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  bool get _unlocked => widget.unlocked;

  /// Set when a hold completes, so lifting that same finger doesn't count
  /// as the tap that locks it again.
  bool _justUnlocked = false;

  @override
  void didUpdateWidget(LockerHoldToUnlock old) {
    super.didUpdateWidget(old);
    if (old.unlocked != _unlocked) _burst.forward(from: 0);
  }

  @override
  void dispose() {
    if (_hold.isAnimating) LockHaptics.stop();
    _hold.dispose();
    _idle.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _unlocked) return;
    LockHaptics.unlocked();
    _justUnlocked = true;
    widget.onUnlocked();
  }

  void _down(PointerDownEvent _) {
    if (_unlocked) return;
    // Ticks ramp up over whatever is left of the hold.
    LockHaptics.holdProgress(_hold.duration! * (1 - _hold.value));
    _hold.forward();
  }

  void _up(PointerUpEvent _) {
    if (_unlocked) {
      if (_justUnlocked) {
        _justUnlocked = false;
        _hold.animateBack(0, duration: const Duration(milliseconds: 500));
        return;
      }
      LockHaptics.locked();
      widget.onLocked();
      return;
    }
    _rewind();
  }

  void _rewind() {
    if (_unlocked) return;
    LockHaptics.stop();
    _hold.animateBack(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final ring = _unlocked ? _alert : _active;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: _unlocked ? 'Locker unlocked. Tap to lock' : 'Hold to unlock',
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerUp: _up,
            onPointerCancel: (_) => _rewind(),
            child: SizedBox.square(
              dimension: s + 20,
              child: AnimatedBuilder(
                animation: Listenable.merge([_hold, _idle, _burst]),
                builder: (context, _) {
                  final hold = Curves.easeOut.transform(_hold.value);
                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Two soft waves breathing out from the rim.
                      for (final offset in const [0.0, 0.5])
                        _Wave(
                          size: s,
                          color: ring,
                          t: (_idle.value + offset) % 1,
                          strength: 0.28 * (1 - hold),
                        ),
                      if (_burst.isAnimating)
                        _Wave(
                          size: s,
                          color: ring,
                          t: Curves.easeOut.transform(_burst.value),
                          strength: 0.7,
                          reach: 0.6,
                          stroke: 3,
                        ),
                      Transform.scale(
                        scale: 1 - 0.05 * hold,
                        child: _Face(
                          size: s,
                          ring: ring,
                          progress: _unlocked ? 0 : hold,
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
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.5),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: Text(
            _unlocked
                ? 'Tap to lock the locker'
                : 'Press and hold to unlock the locker',
            key: ValueKey(_unlocked),
            style: const TextStyle(
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
              fontSize: 13,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
            ),
          ),
        ),
      ],
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.size,
    required this.ring,
    required this.progress,
    required this.unlocked,
  });

  final double size;
  final Color ring;
  final double progress;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer disc with the coloured rim.
          AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF6F1F3).withValues(alpha: 0.92),
              border: Border.all(color: ring, width: 3),
              boxShadow: [
                BoxShadow(color: ring.withValues(alpha: 0.35), blurRadius: 18),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
          ),
          // Inner disc with a fine white rim, like a pressed glass button.
          Container(
            width: size - 18,
            height: size - 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF9F6F7), Color(0xFFEDE6E9)],
              ),
              border: Border.all(color: Colors.white, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
          // The hold ring, sweeping clockwise from the top.
          if (progress > 0)
            CustomPaint(
              size: Size.square(size),
              painter: _ArcPainter(progress: progress),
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
              size: size * 0.27,
            ),
          ),
        ],
      ),
    );
  }
}

class _Wave extends StatelessWidget {
  const _Wave({
    required this.size,
    required this.color,
    required this.t,
    required this.strength,
    this.reach = 0.32,
    this.stroke = 2,
  });

  final double size;
  final Color color;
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
              color: color.withValues(alpha: strength * (1 - t)),
              width: stroke,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      (Offset.zero & size).deflate(1.5),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..color = _brand,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
