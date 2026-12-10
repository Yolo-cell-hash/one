import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/service/lock_haptics.dart';

const _brand = Color(0xFF810055);
const _green = Color(0xFF8DFC63);

const _holdDuration = Duration(milliseconds: 1200);

/// A device page's round unlock button, which breathes soft waves while it
/// waits. Press and hold: the button sinks a little, the green ring sweeps
/// round it and the phone ticks harder and faster; let go early and it
/// rewinds. When the ring closes it knocks twice, ripples and springs open.
/// After [relockAfter] it snaps locked again with a click.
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

  bool _unlocked = false;
  int _secondsLeft = 0;
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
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
    setState(() {
      _unlocked = true;
      _secondsLeft = widget.relockAfter.inSeconds;
    });
    _burst.forward(from: 0);
    widget.onUnlocked?.call();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        _lock();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  /// Snaps shut at once: the ring clears, a click and a ripple.
  void _lock() {
    _ticker?.cancel();
    LockHaptics.locked();
    setState(() => _unlocked = false);
    _hold.value = 0;
    _burst.forward(from: 0);
    widget.onLocked?.call();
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
              ? 'Unlocked, locks again in $_secondsLeft seconds'
              : 'Press and hold to unlock the ${widget.target}',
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

/// The button: a frosted disc with a faint rim, the green ring over
/// [progress] of it, and the padlock, which springs open.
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
        painter: _RingPainter(progress: progress, glow: unlocked),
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

/// A faint white track with the green ring drawn over [progress] of it,
/// clockwise from the top; with [glow], a soft green halo.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.glow});

  final double progress;
  final bool glow;

  static const _stroke = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2 + 1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;

    canvas.drawOval(rect, paint..color = Colors.white.withValues(alpha: 0.55));
    if (glow) {
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke + 6
          ..color = _green.withValues(alpha: 0.35)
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
