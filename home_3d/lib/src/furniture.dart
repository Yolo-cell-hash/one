import 'package:home_3d/src/floor_plan.dart';
import 'package:home_3d/src/mesh.dart';

/// A pot plant, 0.8 m high at a [scale] of 1.
List<Prism> plant(double x, double y, [double scale = 1]) => [
  Prism.round(x, y, 0.15 * scale, 0, 0.3 * scale, 0xFFFFFFFF),
  Prism.round(
    x,
    y,
    0.25 * scale,
    0.3 * scale,
    0.55 * scale,
    0xFF7DBE86,
    sides: 7,
  ),
  Prism.round(
    x,
    y,
    0.17 * scale,
    0.55 * scale,
    0.8 * scale,
    0xFF9AD19F,
    sides: 7,
  ),
];

/// A chair, 0.4 m wide, its backrest on the side [back].
List<Prism> chair(double x, double y, Side back, [int color = 0xFFFFFFFF]) {
  const r = 0.2;
  final seat = switch (back) {
    Side.back => Prism.box(x - r, y - r + 0.06, x + r, y + r, 0, 0.44, color),
    Side.front => Prism.box(x - r, y - r, x + r, y + r - 0.06, 0, 0.44, color),
    Side.left => Prism.box(x - r + 0.06, y - r, x + r, y + r, 0, 0.44, color),
    Side.right => Prism.box(x - r, y - r, x + r - 0.06, y + r, 0, 0.44, color),
  };
  final rest = switch (back) {
    Side.back => Prism.box(x - r, y - r, x + r, y - r + 0.06, 0, 0.85, color),
    Side.front => Prism.box(x - r, y + r - 0.06, x + r, y + r, 0, 0.85, color),
    Side.left => Prism.box(x - r, y - r, x - r + 0.06, y + r, 0, 0.85, color),
    Side.right => Prism.box(x + r - 0.06, y - r, x + r, y + r, 0, 0.85, color),
  };
  return [seat, rest];
}
