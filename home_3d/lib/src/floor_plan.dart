import 'dart:math' as math;
import 'dart:ui';

import 'package:home_3d/src/camera.dart';
import 'package:home_3d/src/device_models.dart';
import 'package:home_3d/src/mesh.dart';

/// A side of a room, or the way a thing faces: front is towards larger y.
enum Side {
  back(0, -1),
  right(1, 0),
  front(0, 1),
  left(-1, 0);

  const Side(this.dx, this.dy);

  /// The way out of the room on this side.
  final double dx, dy;

  Side get opposite => values[(index + 2) % 4];
}

/// What a device looks like in the house. Mock-ups, not to scale. In
/// brackets, the [DeviceSpot.z] each is made for; [DeviceSpot.custom] draws
/// anything else.
enum DeviceModel {
  /// Part of its door, see [DoorPlan] (1).
  doorLock(0.55),

  /// On the front of a wardrobe or cabinet (about 1).
  cupboardLock(0.45),

  /// On top of something, or on the floor (0).
  safe(0.5),

  /// On a wall (2).
  camera(0.28),

  /// On a stand of its own (0).
  postCamera(2.12),

  /// By a door (1.15).
  doorPhone(0.45),

  /// Hanging from the ceiling (1.95).
  pendant(0.25),

  /// On top of something.
  tableLamp(0.56),

  /// Three low lamps on the ground, one of them 3.9 m in front (0).
  gardenLights(0.7),

  /// On top of something (0.47).
  tv(1.15),

  /// High on a wall (2).
  airConditioner(0.34),

  /// On the floor (0).
  speaker(1),
  purifier(0.85),
  fridge(1.9),

  /// Over a hob (1.5).
  chimney(0.8),

  /// On a wall (1–1.9).
  sensor(0.22),

  /// Around a window (0.6).
  curtains(1.6),

  /// A plain box (0).
  box(0.7);

  const DeviceModel(this.pinHeight);

  /// How far above its foot its pin points.
  final double pinHeight;
}

/// Draws a device: its parts, made with [kit], as it looks with [look].
typedef DeviceShape = List<Prism> Function(ModelKit kit, DeviceLook look);

/// Where a device stands or hangs.
class DeviceSpot {
  const DeviceSpot(
    this.model,
    this.x,
    this.y,
    this.z, {
    this.faces = Side.front,
    this.onWall = false,
    this.pinZ,
    this.pinX,
    this.pinY,
  }) : shape = null,
       lightReach = null;

  /// A device of your own design. [shape] should be a top-level or static
  /// function.
  const DeviceSpot.custom(
    DeviceShape this.shape,
    this.x,
    this.y,
    this.z, {
    this.faces = Side.front,
    this.onWall = false,
    this.pinZ,
    this.pinX,
    this.pinY,
    this.lightReach,
  }) : model = DeviceModel.box;

  final DeviceModel model;

  /// Drawn in place of [model].
  final DeviceShape? shape;

  /// For a [shape] that's a light: how many metres of floor it lights.
  final double? lightReach;

  /// The middle of its back, at its foot.
  final double x, y, z;
  final Side faces;

  /// Hangs on the wall behind it, and goes out of sight with that wall.
  final bool onWall;

  /// The tip of its pin, where that isn't just above the device.
  final double? pinX, pinY, pinZ;

  Point3 get pin => Point3(pinX ?? x, pinY ?? y, pinZ ?? z + model.pinHeight);
}

/// The furniture of a room, in the house's own coordinates. Things must not
/// overlap: the drawing order relies on it.
typedef Furniture = List<Prism> Function();

List<Prism> _unfurnished() => const [];

/// A room of the house.
class RoomPlan {
  const RoomPlan({
    required this.id,
    required this.name,
    required this.floor,
    required this.color,
    this.label,
    this.furniture = _unfurnished,
    this.spots = const {},
    this.isOutdoors = false,
  });

  /// A room from [left] and [back], measured to the middle of its walls, so
  /// that neighbours share an edge. For [FloorPlan.fromRooms].
  RoomPlan.rect({
    required this.id,
    required this.name,
    required double left,
    required double back,
    required double width,
    required double depth,
    required this.color,
    this.label,
    this.furniture = _unfurnished,
    this.spots = const {},
    this.isOutdoors = false,
  }) : floor = Bounds(
         left + _t,
         back + _t,
         0,
         left + width - _t,
         back + depth - _t,
         2.4,
       );

  static const _t = WallPlan.thickness / 2;

  final String id;

  /// Written on its floor.
  final String name;

  /// Inside its walls.
  final Bounds floor;

  /// Of its floor, as `0xAARRGGBB`.
  final int color;

  /// Where its name is written on the floor; its middle, if not given.
  final Offset? label;
  final Furniture furniture;

  /// The places of its devices, by [HouseDevice.id].
  final Map<String, DeviceSpot> spots;

  /// A balcony or terrace: [FloorPlan.fromRooms] puts a railing round it.
  final bool isOutdoors;

  Offset get labelAt =>
      label ??
      Offset((floor.minX + floor.maxX) / 2, (floor.minY + floor.maxY) / 2);

  /// A place for the [n]th device that has none in [spots]: side by side
  /// along the front of the room.
  DeviceSpot spareSpot(int n) {
    const step = 0.6;
    final perRow = math.max(
      1,
      ((floor.maxX - floor.minX - 0.6) / step).floor(),
    );
    return DeviceSpot(
      DeviceModel.box,
      floor.minX + 0.5 + step * (n % perRow),
      floor.maxY - 0.15 - step * (n ~/ perRow),
      0,
      faces: Side.back,
      pinZ: 0.7,
    );
  }
}

enum WallKind {
  /// To the outside: full height, and low when it's between the camera and
  /// the rooms.
  outer,

  /// Between two rooms: lower, and see-through.
  inner,

  /// A glass railing.
  railing,
}

/// A hole in a wall, [from]–[to] along it.
class Opening {
  /// Open from the floor up.
  const Opening.doorway(this.from, this.to) : sill = 0, head = 2.05;

  const Opening.window(this.from, this.to, {this.sill = 0.85, this.head = 2});

  final double from, to, sill, head;

  bool get isWindow => sill > 0;
}

/// A straight wall. One that runs left to right has [y0] equal to [y1].
class WallPlan {
  const WallPlan(
    this.x0,
    this.y0,
    this.x1,
    this.y1, {
    this.before,
    this.after,
    this.kind = WallKind.inner,
    this.openings = const [],
  });

  static const thickness = 0.12;

  final double x0, y0, x1, y1;

  /// The rooms on its back or left side, and on its front or right side;
  /// `null` for outside.
  final String? before, after;
  final WallKind kind;
  final List<Opening> openings;

  bool get isAcross => y0 == y1;

  /// Towards [after].
  Side get side => isAcross ? Side.front : Side.right;
}

/// A door that opens when its lock does.
class DoorPlan {
  const DoorPlan({
    required this.room,
    this.deviceId,
    required this.hingeX,
    required this.hingeY,
    required this.width,
    required this.outside,
  });

  final String room;

  /// Its lock, which swings it open; a door without one stays shut.
  final String? deviceId;

  /// The hinge, on the wall's outer face; the door runs from it to the
  /// right or to the front, and swings [outside].
  final double hingeX, hingeY, width;
  final Side outside;

  static const height = 2.02;

  /// Where its lock is. It faces out, where the door is best seen opening.
  DeviceSpot get lockSpot {
    final along = width * 0.85;
    return DeviceSpot(
      DeviceModel.doorLock,
      hingeX + (outside.dx == 0 ? along : 0),
      hingeY + (outside.dx == 0 ? 0 : along),
      1,
      faces: outside,
    );
  }
}

/// A way in from outside, for [FloorPlan.fromRooms]: in the middle of the
/// outer wall on [side] of [room], or [at] of the way along it.
class EntranceDoor {
  const EntranceDoor({
    required this.room,
    required this.side,
    this.lockId,
    this.at = 0.5,
  });

  final String room;
  final Side side;

  /// The [HouseDevice.id] of the lock that opens it.
  final String? lockId;

  /// 0 to 1, from the left or from the back.
  final double at;
}

/// A whole house, in metres: x to the right, y to the front, z up. Its back
/// left corner is at (0, 0).
///
/// Keep it in a `const` or a `final` rather than making one on every build.
class FloorPlan {
  /// A house with every wall given. Walls must not overlap.
  const FloorPlan({
    required this.width,
    required this.depth,
    required this.rooms,
    required this.walls,
    this.doors = const [],
    this.wallHeight = 2.4,
  });

  /// A house from its [rooms] alone. The walls follow from where they are:
  /// low ones between neighbours, high ones with [windows] around the
  /// outside. [doorways] lists the pairs of rooms to walk between.
  ///
  /// Throws an [ArgumentError] for a doorway or entrance with no wall to be
  /// in.
  factory FloorPlan.fromRooms(
    List<RoomPlan> rooms, {
    List<(String, String)> doorways = const [],
    List<EntranceDoor> entrances = const [],
    bool windows = true,
  }) => _fromRooms(rooms, doorways, entrances, windows);

  final double width, depth, wallHeight;
  final List<RoomPlan> rooms;
  final List<WallPlan> walls;
  final List<DoorPlan> doors;

  Bounds get bounds => Bounds(-0.1, -0.1, -0.2, width + 0.1, depth + 0.1, 2);

  RoomPlan? room(String id) => rooms.where((room) => room.id == id).firstOrNull;
}

// ------------------------------------------------------- walls from rooms

FloorPlan _fromRooms(
  List<RoomPlan> rooms,
  List<(String, String)> doorways,
  List<EntranceDoor> entrances,
  bool windows,
) {
  const t = WallPlan.thickness / 2;
  // To the millimetre, so that 0.1 + 0.2 meets 0.3.
  double mm(double v) => (v * 1000).roundToDouble() / 1000;
  double left(RoomPlan r) => mm(r.floor.minX - t);
  double right(RoomPlan r) => mm(r.floor.maxX + t);
  double back(RoomPlan r) => mm(r.floor.minY - t);
  double front(RoomPlan r) => mm(r.floor.maxY + t);

  /// The stretches of the line at [line], cut wherever a room begins or
  /// ends, with the rooms on both sides.
  List<_Stretch> stretches(
    double line,
    double Function(RoomPlan) near,
    double Function(RoomPlan) far,
    double Function(RoomPlan) from,
    double Function(RoomPlan) to,
  ) {
    final touching = [
      for (final r in rooms)
        if (near(r) == line || far(r) == line) r,
    ];
    final cuts = {
      for (final r in touching) ...[from(r), to(r)],
    }.toList()..sort();
    RoomPlan? room(double a, double b, double Function(RoomPlan) edge) =>
        touching
            .where((r) => edge(r) == line && from(r) <= a && to(r) >= b)
            .firstOrNull;
    return [
      for (var i = 0; i + 1 < cuts.length; i++)
        if ((room(cuts[i], cuts[i + 1], far), room(cuts[i], cuts[i + 1], near))
            case (final before, final after)
            when before != null || after != null)
          (from: cuts[i], to: cuts[i + 1], before: before, after: after),
    ];
  }

  final walls = <WallPlan>[];
  void add(_Stretch s, bool isAcross, double line, double from, double to) {
    final inner = s.before != null && s.after != null;
    walls.add(
      WallPlan(
        isAcross ? from : line,
        isAcross ? line : from,
        isAcross ? to : line,
        isAcross ? line : to,
        before: s.before?.id,
        after: s.after?.id,
        kind: inner
            ? WallKind.inner
            : (s.before ?? s.after)!.isOutdoors
            ? WallKind.railing
            : WallKind.outer,
      ),
    );
  }

  // Those that run across go through the corners; the others stop short of
  // them, so that no two overlap.
  for (final line in {
    for (final r in rooms) ...[back(r), front(r)],
  }) {
    final run = stretches(line, back, front, left, right);
    for (final (i, s) in run.indexed) {
      final joinsLast = i > 0 && run[i - 1].to == s.from;
      final joinsNext = i + 1 < run.length && run[i + 1].from == s.to;
      add(
        s,
        true,
        line,
        joinsLast ? s.from : s.from - t,
        joinsNext ? s.to : s.to + t,
      );
    }
  }
  for (final line in {
    for (final r in rooms) ...[left(r), right(r)],
  }) {
    for (final s in stretches(line, left, right, back, front)) {
      add(s, false, line, s.from + t, s.to - t);
    }
  }

  double startOf(WallPlan w) => w.isAcross ? w.x0 : w.y0;
  double lengthOf(WallPlan w) => w.x1 - w.x0 + w.y1 - w.y0;
  int longest(Iterable<int> found) =>
      found.reduce((a, b) => lengthOf(walls[b]) > lengthOf(walls[a]) ? b : a);
  final openings = <int, List<Opening>>{};

  for (final (a, b) in doorways) {
    final shared = [
      for (final (i, w) in walls.indexed)
        if ((w.before == a && w.after == b) || (w.before == b && w.after == a))
          i,
    ];
    if (shared.isEmpty) {
      throw ArgumentError.value((a, b), 'doorways', 'rooms share no wall');
    }
    final i = longest(shared);
    final wall = walls[i];
    final wide = math.min(0.9, lengthOf(wall) * 0.7);
    final from = startOf(wall) + (lengthOf(wall) - wide) / 2;
    openings[i] = [Opening.doorway(from, from + wide)];
  }

  final doors = <DoorPlan>[];
  for (final e in entrances) {
    final found = [
      for (final (i, w) in walls.indexed)
        if (w.kind == WallKind.outer &&
            (w.before == e.room && w.side == e.side ||
                w.after == e.room && w.side.opposite == e.side))
          i,
    ];
    if (found.isEmpty) {
      throw ArgumentError.value(
        '${e.room}, ${e.side.name}',
        'entrances',
        'no outer wall on that side',
      );
    }
    final i = longest(found);
    final wall = walls[i];
    // Clear of the corners.
    const margin = 0.2;
    final wide = math.min(0.95, lengthOf(wall) - 2 * margin);
    final from =
        startOf(wall) + margin + (lengthOf(wall) - 2 * margin - wide) * e.at;
    openings.putIfAbsent(i, () => []).add(Opening.doorway(from, from + wide));
    doors.add(
      DoorPlan(
        room: e.room,
        deviceId: e.lockId,
        hingeX: wall.isAcross ? from : wall.x0 + e.side.dx * t,
        hingeY: wall.isAcross ? wall.y0 + e.side.dy * t : from,
        width: wide,
        outside: e.side,
      ),
    );
  }

  return FloorPlan(
    width: rooms.map(right).reduce(math.max),
    depth: rooms.map(front).reduce(math.max),
    rooms: rooms,
    doors: doors,
    walls: [
      for (final (i, w) in walls.indexed)
        WallPlan(
          w.x0,
          w.y0,
          w.x1,
          w.y1,
          before: w.before,
          after: w.after,
          kind: w.kind,
          openings:
              (openings[i]?..sort((a, b) => a.from.compareTo(b.from))) ??
              [
                if (windows && w.kind == WallKind.outer && lengthOf(w) > 1.6)
                  _windowIn(startOf(w), lengthOf(w)),
              ],
        ),
    ],
  );
}

typedef _Stretch = ({
  double from,
  double to,
  RoomPlan? before,
  RoomPlan? after,
});

Opening _windowIn(double start, double length) {
  final wide = math.min(2.0, length * 0.45);
  final from = start + (length - wide) / 2;
  return Opening.window(from, from + wide);
}
