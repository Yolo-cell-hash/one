import 'package:flutter/painting.dart';

import 'package:home_3d/src/house_device.dart';

/// The colours of a pin: its body, the icon on it, and its outline.
class PinColors {
  const PinColors({
    required this.fill,
    this.glyph = const Color(0xFFFFFFFF),
    this.rim = const Color(0xFFFFFFFF),
  });

  final Color fill, glyph, rim;
}

/// Fits the 3D home to the app around it.
class Home3DTheme {
  const Home3DTheme({
    this.accent = const Color(0xFF3F51B5),
    this.background = const Color(0xFFFAFAFA),
    this.labelStyle = const TextStyle(fontWeight: FontWeight.w700),
    this.pins = const {},
  });

  /// The brand colour: the pins of devices that are on.
  final Color accent;

  /// The page behind the house. The view doesn't paint it; rooms that aren't
  /// picked fade towards it.
  final Color background;

  /// The rooms' names. Without a font family they're in the app's own. The
  /// size is set by the view, to suit the zoom.
  final TextStyle labelStyle;

  /// Colours for some kinds of pin, in place of the usual ones.
  final Map<PinTone, PinColors> pins;

  PinColors pin(PinTone tone) =>
      pins[tone] ??
      switch (tone) {
        PinTone.active => PinColors(fill: accent),
        PinTone.idle => PinColors(
          fill: const Color(0xFFFFFFFF),
          glyph: accent,
          rim: Color.lerp(accent, const Color(0xFFFFFFFF), 0.5)!,
        ),
        PinTone.open => const PinColors(fill: Color(0xFF2FA82F)),
        PinTone.warning => const PinColors(fill: Color(0xFFE99A07)),
        PinTone.unavailable => const PinColors(fill: Color(0xFF9B95A1)),
      };
}
