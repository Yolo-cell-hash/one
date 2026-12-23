import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/screens/assistant_screen.dart';

/// Gia's face: the glowing orb. With [pulsing] it breathes slowly — a small
/// swell and a soft halo, enough to look alive without pulling the eye.
/// It holds still when the phone asks for reduced motion.
class GiaOrb extends StatefulWidget {
  const GiaOrb({super.key, required this.size, this.pulsing = false});

  final double size;
  final bool pulsing;

  @override
  State<GiaOrb> createState() => _GiaOrbState();
}

class _GiaOrbState extends State<GiaOrb> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );
  late final _breath = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutSine,
  );

  void _sync() {
    final pulse = widget.pulsing && !MediaQuery.disableAnimationsOf(context);
    if (pulse && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!pulse) {
      _controller.value = 0;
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
    if (old.pulsing != widget.pulsing) _sync();
  }

  @override
  void dispose() {
    _breath.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final orb = Image.asset(
      'images/gia_orb.png',
      package: 'godrej_one_sdk',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
    );
    if (!widget.pulsing) return orb;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _breath,
        child: orb,
        builder: (_, child) {
          final t = _breath.value;
          return Transform.scale(
            scale: 1 + 0.045 * t,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(
                      0xFFB04CFF,
                    ).withValues(alpha: 0.18 + 0.16 * t),
                    blurRadius: size * (0.16 + 0.16 * t),
                    spreadRadius: size * 0.02 * t,
                  ),
                ],
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

/// Home's floating button that opens the chat with Gia.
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
        child: const GiaOrb(size: size, pulsing: true),
      ),
    );
  }
}
