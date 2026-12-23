import 'package:home_3d/src/floor_plan.dart';
import 'package:home_3d/src/mesh.dart';

/// How a device is doing, as it's drawn. Each runs from 0 to 1, and glides
/// between them.
class DeviceLook {
  const DeviceLook({this.on = 1, this.level = 1, this.open = 0});

  /// Switched on, or armed.
  final double on;

  /// A light's brightness, already 0 while it's off.
  final double level;

  /// A lock that's open.
  final double open;
}

const _dark = 0xFF37313E;
const _darker = 0xFF2A2530;
const _shell = 0xFFFFFFFF;
const _trim = 0xFFDAD5E0;
const _steel = 0xFFC7CBD4;
const _green = 0xFF5ED23A;
const _lampOff = 0xFFE9E4EE;
const _lampOn = 0xFFFFD766;

/// Makes a device's parts. A device is drawn around its back: u runs along
/// it, v out of it into the room, and z up from its foot, all in metres. The
/// kit turns and moves them to where the device is.
class ModelKit {
  const ModelKit(this.spot, {this.accent = 0xFF3F51B5});

  final DeviceSpot spot;

  /// The theme's accent colour, as `0xAARRGGBB`.
  final int accent;

  /// A box from ([u0], [v0]) to ([u1], [v1]).
  Prism box(
    double u0,
    double v0,
    double u1,
    double v1,
    double z0,
    double z1,
    int color,
  ) {
    final (ax, ay) = _place(spot, u0, v0);
    final (bx, by) = _place(spot, u1, v1);
    return Prism.box(
      ax < bx ? ax : bx,
      ay < by ? ay : by,
      ax < bx ? bx : ax,
      ay < by ? by : ay,
      spot.z + z0,
      spot.z + z1,
      color,
    );
  }

  /// A cylinder of radius [r].
  Prism round(
    double u,
    double v,
    double r,
    double z0,
    double z1,
    int color, {
    int sides = 12,
  }) {
    final (x, y) = _place(spot, u, v);
    return Prism.round(x, y, r, spot.z + z0, spot.z + z1, color, sides: sides);
  }
}

/// The device at [spot], in the house's own coordinates.
List<Prism> modelOf(
  DeviceSpot spot,
  DeviceLook look, {
  int accent = 0xFF3F51B5,
}) {
  final kit = ModelKit(spot, accent: accent);
  if (spot.shape case final shape?) return shape(kit, look);
  final ModelKit(:box, :round) = kit;
  final status = mix(0xFFB9B3C1, _green, look.on);
  final glow = mix(_lampOff, _lampOn, look.level);
  // A lock's light: green while it's open.
  final lockLight = mix(0xFFF2EDF6, _green, look.open);

  return switch (spot.model) {
    // Drawn on its door.
    DeviceModel.doorLock => const [],
    DeviceModel.cupboardLock => [
      box(-0.09, 0, 0.09, 0.05, 0, 0.3, _dark),
      box(-0.045, 0.05, 0.045, 0.06, 0.17, 0.25, lockLight),
    ],
    DeviceModel.safe => [
      box(-0.33, 0.04, 0.33, 0.4, 0, 0.42, _shell),
      if (look.open < 0.5) ...[
        box(-0.28, 0.4, 0.28, 0.42, 0.05, 0.37, _trim),
        box(-0.2, 0.42, -0.06, 0.435, 0.1, 0.32, _dark),
        box(0.1, 0.42, 0.18, 0.45, 0.18, 0.24, _steel),
      ] else ...[
        box(-0.28, 0.4, 0.28, 0.41, 0.05, 0.37, _darker),
        box(0.28, 0.4, 0.31, 0.88, 0.05, 0.37, _trim),
        box(-0.12, 0.41, 0.12, 0.42, 0.05, 0.12, _green),
      ],
    ],
    DeviceModel.camera => [
      box(-0.03, 0, 0.03, 0.1, 0.08, 0.14, _trim),
      box(-0.06, 0.1, 0.06, 0.36, 0.04, 0.18, _shell),
      box(-0.05, 0.36, 0.05, 0.38, 0.05, 0.17, _darker),
    ],
    DeviceModel.postCamera => [
      round(0, 0, 0.03, 0, 1.72, _trim, sides: 8),
      round(0, 0, 0.12, 1.72, 1.86, _shell),
      round(0, 0, 0.1, 1.86, 1.98, _dark),
    ],
    DeviceModel.doorPhone => [
      box(-0.14, 0, 0.14, 0.04, 0, 0.36, _shell),
      box(-0.11, 0.04, 0.11, 0.05, 0.12, 0.32, _dark),
      box(-0.03, 0.04, 0.03, 0.05, 0.03, 0.08, accent),
    ],
    DeviceModel.pendant => [
      round(0, 0, 0.012, 0.16, 0.45, _trim, sides: 4),
      round(0, 0, 0.12, 0.1, 0.16, _shell),
      round(0, 0, 0.27, 0, 0.1, glow, sides: 16),
    ],
    DeviceModel.tableLamp => [
      round(0, 0, 0.09, 0, 0.03, _trim),
      round(0, 0, 0.018, 0.03, 0.22, _trim, sides: 6),
      round(0, 0, 0.15, 0.22, 0.44, glow),
    ],
    DeviceModel.gardenLights => [
      for (final (u, v) in const [(-0.12, 0.0), (0.35, 0.05), (0.62, 3.9)]) ...[
        round(u, v, 0.05, 0.004, 0.36, _trim, sides: 8),
        round(u, v, 0.075, 0.36, 0.5, glow, sides: 10),
      ],
    ],
    DeviceModel.tv => [
      box(-0.3, 0.04, 0.3, 0.2, 0, 0.03, _dark),
      box(-0.9, 0.06, 0.9, 0.12, 0.03, 1.05, _darker),
      box(
        -0.87,
        0.12,
        0.87,
        0.125,
        0.07,
        1.02,
        mix(0xFF443D4C, 0xFF7FD3F7, look.on),
      ),
    ],
    DeviceModel.airConditioner => [
      box(-0.45, 0, 0.45, 0.2, 0, 0.28, _shell),
      box(-0.42, 0.2, 0.42, 0.21, 0.03, 0.08, mix(_trim, 0xFF7FD3F7, look.on)),
    ],
    DeviceModel.speaker => [
      round(0, 0.12, 0.14, 0, 0.82, _dark),
      round(0, 0.12, 0.14, 0.82, 0.85, mix(_steel, 0xFFBE4C97, look.on)),
    ],
    DeviceModel.purifier => [
      round(0, 0, 0.18, 0, 0.62, _shell),
      round(0, 0, 0.14, 0.62, 0.66, mix(_steel, 0xFF7FE3C0, look.on)),
    ],
    DeviceModel.fridge => [
      box(-0.38, 0, 0.38, 0.62, 0, 1.78, 0xFFE6E8EE),
      box(-0.36, 0.62, 0.36, 0.64, 0.05, 1.02, 0xFFD6D9E1),
      box(-0.36, 0.62, 0.36, 0.64, 1.07, 1.73, 0xFFD6D9E1),
      box(-0.3, 0.64, -0.26, 0.68, 0.5, 1.6, _dark),
      box(0.05, 0.64, 0.25, 0.65, 1.3, 1.5, mix(_dark, 0xFF7FD3F7, look.on)),
    ],
    DeviceModel.chimney => [
      box(-0.42, 0.03, 0.42, 0.52, 0, 0.12, _steel),
      box(-0.16, 0.03, 0.16, 0.32, 0.12, 0.72, 0xFFD9DCE3),
      box(-0.34, 0.52, 0.34, 0.53, 0.04, 0.08, mix(_dark, _lampOn, look.on)),
    ],
    DeviceModel.sensor => [
      box(-0.09, 0, 0.09, 0.06, 0, 0.14, _shell),
      box(-0.03, 0.06, 0.03, 0.07, 0.04, 0.1, status),
    ],
    DeviceModel.curtains => [
      box(-1.1, 0, 1.1, 0.04, 1.5, 1.55, _dark),
      // Drawn aside while it's on.
      box(-1.08, 0, -0.2 - 0.5 * look.on, 0.05, 0, 1.5, 0xFFC3A9E2),
      box(0.2 + 0.5 * look.on, 0, 1.08, 0.05, 0, 1.5, 0xFFC3A9E2),
    ],
    DeviceModel.box => [
      box(-0.16, 0, 0.16, 0.3, 0, 0.5, _shell),
      box(-0.05, 0.3, 0.05, 0.31, 0.3, 0.4, status),
    ],
  };
}

/// Where the light of the device at [spot] falls from, how far it reaches;
/// empty for anything but a light.
List<(double x, double y, double reach)> lightsOf(DeviceSpot spot) =>
    switch (spot.model) {
      _ when spot.lightReach != null => [(spot.x, spot.y, spot.lightReach!)],
      DeviceModel.pendant => [(spot.x, spot.y, 2.7)],
      DeviceModel.tableLamp => [(spot.x, spot.y, 1.9)],
      DeviceModel.gardenLights => [
        for (final (u, v) in const [(0.1, 0.1), (0.62, 3.9)])
          (_place(spot, u, v).$1, _place(spot, u, v).$2, 1.7),
      ],
      _ => const [],
    };

(double, double) _place(DeviceSpot spot, double u, double v) =>
    switch (spot.faces) {
      Side.front => (spot.x + u, spot.y + v),
      Side.back => (spot.x - u, spot.y - v),
      Side.right => (spot.x + v, spot.y - u),
      Side.left => (spot.x - v, spot.y + u),
    };
