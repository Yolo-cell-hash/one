import 'dart:math' as math;
import 'dart:ui';

/// The 3D home's space: metres, with x to the right and y to the front of
/// the floor plan, and z up.
class Point3 {
  const Point3(this.x, this.y, this.z);

  final double x, y, z;

  static Point3 lerp(Point3 a, Point3 b, double t) => Point3(
    a.x + (b.x - a.x) * t,
    a.y + (b.y - a.y) * t,
    a.z + (b.z - a.z) * t,
  );
}

/// An upright box: what the camera frames, and what things are sorted by.
class Bounds {
  const Bounds(
    this.minX,
    this.minY,
    this.minZ,
    this.maxX,
    this.maxY,
    this.maxZ,
  );

  final double minX, minY, minZ, maxX, maxY, maxZ;

  bool containsFloor(double x, double y) =>
      x >= minX && x <= maxX && y >= minY && y <= maxY;
}

/// Where the camera is: turned by [yaw] and tilted down by [pitch] around
/// the point it looks at, [distance] metres away.
class CameraPose {
  const CameraPose({
    required this.yaw,
    required this.pitch,
    required this.distance,
    required this.target,
    this.shift = Offset.zero,
  });

  /// 0 looks from the front of the house; more turns it anticlockwise, seen
  /// from above.
  final double yaw;

  /// 0 is level with the floor, a quarter turn straight down.
  final double pitch;
  final double distance;
  final Point3 target;

  /// How far from the middle of the view [target] sits, in pixels.
  final Offset shift;

  static const straightDown = math.pi / 2;

  CameraPose copyWith({
    double? yaw,
    double? pitch,
    double? distance,
    Point3? target,
    Offset? shift,
  }) => CameraPose(
    yaw: yaw ?? this.yaw,
    pitch: pitch ?? this.pitch,
    distance: distance ?? this.distance,
    target: target ?? this.target,
    shift: shift ?? this.shift,
  );

  /// Turns the short way round, and zooms evenly.
  static CameraPose lerp(CameraPose a, CameraPose b, double t) {
    var turn = (b.yaw - a.yaw) % (2 * math.pi);
    if (turn > math.pi) turn -= 2 * math.pi;
    return CameraPose(
      yaw: a.yaw + turn * t,
      pitch: a.pitch + (b.pitch - a.pitch) * t,
      distance: a.distance * math.pow(b.distance / a.distance, t),
      target: Point3.lerp(a.target, b.target, t),
      shift: Offset.lerp(a.shift, b.shift, t)!,
    );
  }

  /// The pose from [yaw] and [pitch] that shows all of [box] inside
  /// [area] of a view of [size].
  static CameraPose framing(
    Bounds box, {
    required double yaw,
    required double pitch,
    required Size size,
    required Rect area,
  }) {
    var pose = CameraPose(
      yaw: yaw,
      pitch: pitch,
      distance: 20,
      target: Point3(
        (box.minX + box.maxX) / 2,
        (box.minY + box.maxY) / 2,
        (box.minZ + box.maxZ) / 2,
      ),
    );
    var near = 2.0, far = 120.0;
    late Rect seen;
    for (var i = 0; i < 24; i++) {
      final distance = (near + far) / 2;
      pose = pose.copyWith(distance: distance);
      final view = Projection(pose, size);
      seen = _extent(view, box) ?? Rect.largest;
      if (seen.width > area.width || seen.height > area.height) {
        near = distance;
      } else {
        far = distance;
      }
    }
    return pose.copyWith(shift: area.center - seen.center);
  }

  static Rect? _extent(Projection view, Bounds box) {
    var left = double.infinity, top = double.infinity;
    var right = -double.infinity, bottom = -double.infinity;
    for (final x in [box.minX, box.maxX]) {
      for (final y in [box.minY, box.maxY]) {
        for (final z in [box.minZ, box.maxZ]) {
          if (!view.project(x, y, z)) return null;
          left = math.min(left, view.px);
          right = math.max(right, view.px);
          top = math.min(top, view.py);
          bottom = math.max(bottom, view.py);
        }
      }
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

/// Turns points of the house into points on screen, for one [pose].
class Projection {
  Projection(this.pose, this.size)
    : _sinYaw = math.sin(pose.yaw),
      _cosYaw = math.cos(pose.yaw),
      _sinPitch = math.sin(pose.pitch),
      _cosPitch = math.cos(pose.pitch),
      focal = size.shortestSide * 2.1,
      centre = size.center(pose.shift);

  final CameraPose pose;
  final Size size;
  final double focal;
  final Offset centre;
  final double _sinYaw, _cosYaw, _sinPitch, _cosPitch;

  /// Closer than this, or behind the camera, isn't drawn.
  static const _nearest = 0.4;

  /// Where the camera itself is.
  late final Point3 eye = Point3(
    pose.target.x - _sinYaw * _cosPitch * pose.distance,
    pose.target.y + _cosYaw * _cosPitch * pose.distance,
    pose.target.z + _sinPitch * pose.distance,
  );

  /// The way from the house to the camera, along the floor.
  Offset get towardsCamera => Offset(-_sinYaw, _cosYaw);

  /// How much the floor is foreshortened: 1 seen from straight above.
  double get flatness => _sinPitch;

  /// The last projected point, and how far in front of the camera it is.
  /// Fields rather than a return value: it's called for every corner of
  /// every shape, every frame.
  double px = 0, py = 0, depth = 0;

  /// Projects a point into [px], [py] and [depth]. `false` when it isn't in
  /// front of the camera.
  bool project(double x, double y, double z) {
    final dx = x - pose.target.x;
    final dy = y - pose.target.y;
    final dz = z - pose.target.z;
    final ahead = dx * _sinYaw - dy * _cosYaw;
    depth = pose.distance + ahead * _cosPitch - dz * _sinPitch;
    if (depth < _nearest) return false;
    final scale = focal / depth;
    px = centre.dx + (dx * _cosYaw + dy * _sinYaw) * scale;
    py = centre.dy - (ahead * _sinPitch + dz * _cosPitch) * scale;
    return true;
  }

  Offset? point(double x, double y, double z) =>
      project(x, y, z) ? Offset(px, py) : null;

  /// Pixels a metre takes up at the last projected point.
  double get scaleAtPoint => focal / depth;

  /// The spot on the floor that shows at [screen], or `null` above the
  /// horizon.
  Offset? floorAt(Offset screen) {
    final sx = (screen.dx - centre.dx) / focal;
    final sy = (centre.dy - screen.dy) / focal;
    // The ray through that pixel, as steps along the floor and down.
    final ahead = _cosPitch + sy * _sinPitch;
    final rise = -_sinPitch + sy * _cosPitch;
    if (rise >= -1e-6) return null;
    final t = -eye.z / rise;
    return Offset(
      eye.x + t * (sx * _cosYaw + ahead * _sinYaw),
      eye.y + t * (sx * _sinYaw - ahead * _cosYaw),
    );
  }
}
