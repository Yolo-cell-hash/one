import 'package:flutter/material.dart';

/// The design's soft grey card — Home's devices, "Add Space", Gia's starter
/// questions: a [SoftTileShadow] and a [SoftTileSurface] together.
class SoftTile extends StatelessWidget {
  const SoftTile({
    super.key,
    required this.child,
    this.color = fill,
    this.lifted = false,
    this.height = defaultHeight,
  });

  static const radius = 26.0;
  static const fill = Color(0xFFF5F5F5);
  static const defaultHeight = 114.0;

  final Widget child;
  final Color color;

  /// A stronger shadow, for a card raised above the others.
  final bool lifted;

  /// `null` fits the card to its [child].
  final double? height;

  @override
  Widget build(BuildContext context) {
    return SoftTileShadow(
      lifted: lifted,
      child: SoftTileSurface(color: color, height: height, child: child),
    );
  }
}

/// The card's glass face: a white rim and a fill that brightens toward the
/// bottom edge.
class SoftTileSurface extends StatelessWidget {
  const SoftTileSurface({
    super.key,
    required this.child,
    this.color = SoftTile.fill,
    this.height = SoftTile.defaultHeight,
  });

  final Widget child;
  final Color color;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SoftTile.radius),
        border: Border.all(color: Colors.white, width: 1.2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color, Color.lerp(color, Colors.white, 0.6)!],
          stops: const [0, 0.82, 1],
        ),
      ),
      child: child,
    );
  }
}

/// The card's shadow, kept apart from its face so a card that grows into
/// its page can be clipped without clipping the shadow away.
class SoftTileShadow extends StatelessWidget {
  const SoftTileShadow({super.key, required this.child, this.lifted = false});

  final Widget child;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SoftTile.radius),
        // Fitted to the design's measured shadow: dark right under the
        // card, a soft grey band below it, and little to the sides.
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: lifted ? 0.12 : 0.08),
            blurRadius: lifted ? 12 : 8,
            spreadRadius: -1,
            offset: Offset(0, lifted ? 6 : 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: lifted ? 0.16 : 0.11),
            blurRadius: lifted ? 32 : 24,
            spreadRadius: -8,
            offset: Offset(0, lifted ? 22 : 16),
          ),
        ],
      ),
      child: child,
    );
  }
}
