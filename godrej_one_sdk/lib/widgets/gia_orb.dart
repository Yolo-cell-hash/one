import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:godrej_one_sdk/screens/assistant_screen.dart';

/// Gia's face: a ball of light, folding slowly in on itself,
/// drawn by `shaders/gia_orb.frag`.
///
/// While [animated] it flows, and beats like a calm heart — for good, or
/// [beats] times whenever it comes into view, and then rests. Otherwise, and
/// when the phone asks for reduced motion, it is a still of the same orb. Until the shader has loaded, or where it
/// can't, it's the picture it was modelled on.
class GiaOrb extends StatefulWidget {
  const GiaOrb({
    super.key,
    required this.size,
    this.animated = false,
    this.beats,
  });

  final double size;
  final bool animated;

  /// How many times it beats on coming into view; `null` never rests.
  final int? beats;

  /// Loads the shader ahead of the first orb, so it's ready when shown.
  static Future<void> warmUp() => _loadProgram();

  @override
  State<GiaOrb> createState() => _GiaOrbState();
}

/// One full round of the motion, after which it repeats without a seam.
const _loop = Duration(seconds: 36);

const _beat = Duration(seconds: 2);

/// How long a counted run waits before its first beat, in beats, so the
/// page has settled when it starts.
const _leadIn = 0.3;

/// How much bigger the ball gets at the top of a beat.
const _swell = 0.075;

/// About 60 frames a second: smooth for the beat, and lighter on the battery
/// than the full rate of a 120 Hz screen.
const _frame = Duration(milliseconds: 12);

/// The still orb's place in the loop.
const _stillPhase = 0.35;

/// How far the halo reaches past the ball, as a share of its radius.
const _haloReach = 0.42;

/// Loaded once for every orb; `null` where shaders can't run.
ui.FragmentProgram? _program;
Future<void>? _loading;

Future<void> _loadProgram() => _loading ??= () async {
  // The first is its name inside a host app, the second when the SDK runs
  // on its own.
  const names = [
    'packages/godrej_one_sdk/shaders/gia_orb.frag',
    'shaders/gia_orb.frag',
  ];
  for (final name in names) {
    try {
      _program = await ui.FragmentProgram.fromAsset(name);
      return;
    } catch (error) {
      debugPrint('GiaOrb: $name not loaded ($error)');
    }
  }
}();

class _GiaOrbState extends State<GiaOrb> {
  final _motion = _OrbMotion();
  late final AppLifecycleListener _lifecycle;
  ui.FragmentShader? _shader;

  /// Whether it is on screen and free to move, resting or not.
  bool _live = false;

  Timer? _wait;
  int? _callback;
  Duration? _last;

  @override
  void initState() {
    super.initState();
    // Coming back to the app counts as coming into view.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (_live && widget.beats != null) _start();
      },
    );
    _shader = _program?.fragmentShader();
    if (_shader == null) {
      _loadProgram().then((_) {
        if (!mounted || _program == null) return;
        setState(() => _shader = _program!.fragmentShader());
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GiaOrb old) {
    super.didUpdateWidget(old);
    _sync();
  }

  /// Runs while it should move and is on screen: a page over it or another
  /// tab mutes its [TickerMode].
  void _sync() {
    final run =
        widget.animated &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (run == _live) return;
    _live = run;
    run ? _start() : _stop();
  }

  void _start() {
    _stop();
    if (widget.beats != null) _motion.beats = -_leadIn;
    _next();
  }

  /// Waits, then moves on the next frame. Frames stop while the app is in
  /// the background, and the orb with them.
  void _next() {
    _wait = Timer(_frame, () {
      _wait = null;
      _callback = SchedulerBinding.instance.scheduleFrameCallback((now) {
        _callback = null;
        final step = now - (_last ?? now);
        _last = now;
        // Carries on from where it was after a pause, rather than jumping.
        if (step < const Duration(milliseconds: 250)) {
          if (!_motion.advance(step, widget.beats)) return _stop();
        }
        _next();
      });
    });
  }

  void _stop() {
    _wait?.cancel();
    _wait = null;
    if (_callback case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    _callback = null;
    _last = null;
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    _motion.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final shader = _shader;
    return SizedBox.square(
      dimension: size,
      child: shader == null
          ? Image.asset(
              'images/gia_orb.png',
              package: 'godrej_one_sdk',
              filterQuality: FilterQuality.medium,
            )
          : RepaintBoundary(
              child: CustomPaint(
                painter: _OrbPainter(
                  shader: shader,
                  motion: _motion,
                  halo: widget.animated,
                ),
              ),
            ),
    );
  }
}

/// Where the orb is in its movement.
class _OrbMotion extends ChangeNotifier {
  /// The flow inside it, 0 to 2*pi.
  double phase = _stillPhase;

  /// Heartbeats so far; below zero while waiting for the first.
  double beats = 0;

  /// Moves on by [step], up to [limit] beats. Returns whether there is more
  /// to come.
  bool advance(Duration step, int? limit) {
    beats += step.inMicroseconds / _beat.inMicroseconds;
    var pace = 1.0;
    if (limit != null) {
      if (beats >= limit) beats = limit.toDouble();
      // The flow slows to a stop over the last beat.
      pace = (limit - beats).clamp(0.0, 1.0);
    }
    phase =
        (phase +
            pace * 2 * math.pi * step.inMicroseconds / _loop.inMicroseconds) %
        (2 * math.pi);
    notifyListeners();
    return limit == null || beats < limit;
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.shader, required this.motion, required this.halo})
    : super(repaint: motion);

  final ui.FragmentShader shader;
  final _OrbMotion motion;

  /// Lets the glow spill past the ball.
  final bool halo;

  /// A quick swell, then a slower settling, from 0 to 1 and back.
  static double _pulseAt(double beat) => beat < 0.3
      ? Curves.easeInOutSine.transform(beat / 0.3)
      : 1 - Curves.easeInOutSine.transform((beat - 0.3) / 0.7);

  @override
  void paint(Canvas canvas, Size size) {
    final beat = halo ? math.max(motion.beats, 0) % 1.0 : 0.0;
    final pulse = halo ? _pulseAt(beat) : 0.0;
    final radius = size.width / 2 * (1 + _swell * pulse);
    final side = halo ? radius * 2 * (1 + _haloReach) : size.width;
    shader
      ..setFloat(0, side)
      ..setFloat(1, radius)
      ..setFloat(2, motion.phase)
      ..setFloat(3, halo ? 1 : 0)
      // A still orb glows as it does partway through a beat.
      ..setFloat(4, halo ? pulse : 0.4)
      ..setFloat(5, beat);
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2)
      ..drawRect(Rect.fromLTWH(0, 0, side, side), Paint()..shader = shader)
      ..restore();
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.shader != shader || old.motion != motion || old.halo != halo;
}

/// Home's floating button that opens the chat with Gia. It beats three
/// times whenever Home comes into view, then rests.
class GiaButton extends StatelessWidget {
  const GiaButton({super.key});

  static const size = 58.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Ask $assistantName, your Godrej ONE assistant',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openAssistant(context),
        child: const GiaOrb(size: size, animated: true, beats: 3),
      ),
    );
  }
}
