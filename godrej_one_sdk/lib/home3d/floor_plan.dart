import 'package:godrej_one_sdk/home3d/camera.dart';
import 'package:godrej_one_sdk/home3d/mesh.dart';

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

/// What a device looks like in the house. Mock-ups, not to scale.
enum DeviceModel {
  /// Part of its door: see [DoorPlan].
  doorLock,
  cupboardLock,
  safe,
  camera,
  postCamera,
  doorPhone,
  pendant,
  tableLamp,
  gardenLights,
  tv,
  airConditioner,
  speaker,
  purifier,
  fridge,
  chimney,
  sensor,
  curtains,

  /// A plain box, for a device the plan doesn't know.
  box,
}

/// Where a device stands or hangs.
class DeviceSpot {
  const DeviceSpot(
    this.model,
    this.x,
    this.y,
    this.z, {
    this.faces = Side.front,
    this.onWall = false,
    required this.pinZ,
    this.pinX,
    this.pinY,
  });

  final DeviceModel model;

  /// The middle of its back, at its foot.
  final double x, y, z;
  final Side faces;

  /// Hangs on the wall behind it, and goes out of sight with that wall.
  final bool onWall;

  /// The tip of its pin.
  final double pinZ;
  final double? pinX, pinY;

  Point3 get pin => Point3(pinX ?? x, pinY ?? y, pinZ);
}

/// A piece of furniture, already in the house's own coordinates.
typedef Furniture = List<Prism> Function();

/// A room of the 3D home, for the space of the same id.
class RoomPlan {
  const RoomPlan({
    required this.id,
    required this.floor,
    required this.color,
    required this.label,
    required this.furniture,
    required this.spots,
  });

  final String id;

  /// Inside its walls.
  final Bounds floor;
  final int color;

  /// Where its name is written on the floor.
  final Offset2 label;
  final Furniture furniture;

  /// By `Space.deviceKeyOf`.
  final Map<String, DeviceSpot> spots;

  /// A place for the [n]th device that has none in [spots]: side by side
  /// along the front of the room.
  DeviceSpot spareSpot(int n) {
    const step = 0.6;
    final perRow = ((floor.maxX - floor.minX - 0.6) / step).floor();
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

typedef Offset2 = (double, double);

enum WallKind {
  /// To the outside: full height, and low when it's between the camera and
  /// the rooms.
  outer,

  /// Between two rooms: lower, and see-through.
  inner,

  /// The balcony's glass railing.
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
    required this.deviceKey,
    required this.hingeX,
    required this.hingeY,
    required this.width,
    required this.outside,
  });

  final String room, deviceKey;

  /// The hinge, on the wall's outer face; the door runs from it to the
  /// right or to the front, and swings [outside].
  final double hingeX, hingeY, width;
  final Side outside;

  static const height = 2.02;
}

/// The whole house: an example home with a room for each of the app's
/// spaces. Only data — `HouseModel` draws it.
abstract final class FloorPlan {
  static const width = 12.4, depth = 9.0;
  static const wallHeight = 2.4;

  static const bounds = Bounds(-0.1, -0.1, -0.2, width + 0.1, depth + 0.1, 2);

  // Where the inner walls run.
  static const _row = 4.7;
  static const _t = WallPlan.thickness / 2;

  static RoomPlan? room(String id) =>
      rooms.where((room) => room.id == id).firstOrNull;

  static const walls = [
    // Along the back.
    WallPlan(
      -_t,
      0,
      4.8,
      0,
      after: 'master_bedroom',
      kind: WallKind.outer,
      openings: [Opening.window(0.7, 2.5)],
    ),
    WallPlan(
      4.8,
      0,
      9.7 + _t,
      0,
      after: 'living_room',
      kind: WallKind.outer,
      openings: [Opening.window(5.15, 6.0), Opening.window(8.85, 9.5)],
    ),
    WallPlan(9.7 + _t, 0, width, 0, after: 'balcony', kind: WallKind.railing),
    // Across the middle.
    WallPlan(-_t, _row, 3.9, _row, before: 'master_bedroom', after: 'kitchen'),
    WallPlan(
      3.9,
      _row,
      4.8,
      _row,
      before: 'master_bedroom',
      after: 'dining',
      openings: [Opening.doorway(3.98, 4.72)],
    ),
    WallPlan(
      4.8,
      _row,
      7.9,
      _row,
      before: 'living_room',
      after: 'dining',
      openings: [Opening.doorway(6.75, 7.75)],
    ),
    WallPlan(7.9, _row, 9.7, _row, before: 'living_room', after: 'entrance'),
    WallPlan(
      9.7,
      _row,
      width + _t,
      _row,
      before: 'balcony',
      after: 'entrance',
      openings: [Opening.window(10.2, 11.7)],
    ),
    // Along the front.
    WallPlan(
      -_t,
      depth,
      3.9,
      depth,
      before: 'kitchen',
      kind: WallKind.outer,
      openings: [Opening.window(1.1, 2.7)],
    ),
    WallPlan(
      3.9,
      depth,
      7.9,
      depth,
      before: 'dining',
      kind: WallKind.outer,
      openings: [Opening.window(4.9, 6.9)],
    ),
    WallPlan(
      7.9,
      depth,
      width + _t,
      depth,
      before: 'entrance',
      kind: WallKind.outer,
      openings: [Opening.doorway(8.9, 9.85)],
    ),
    // Front to back.
    WallPlan(
      0,
      _t,
      0,
      _row - _t,
      after: 'master_bedroom',
      kind: WallKind.outer,
      openings: [Opening.window(1.4, 3.2)],
    ),
    WallPlan(
      0,
      _row + _t,
      0,
      depth - _t,
      after: 'kitchen',
      kind: WallKind.outer,
      openings: [Opening.window(5.9, 7.5)],
    ),
    WallPlan(
      4.8,
      _t,
      4.8,
      _row - _t,
      before: 'master_bedroom',
      after: 'living_room',
    ),
    WallPlan(
      9.7,
      _t,
      9.7,
      _row - _t,
      before: 'living_room',
      after: 'balcony',
      openings: [Opening.doorway(2.4, 3.9)],
    ),
    WallPlan(
      width,
      0,
      width,
      _row - _t,
      before: 'balcony',
      kind: WallKind.railing,
    ),
    WallPlan(
      3.9,
      _row + _t,
      3.9,
      depth - _t,
      before: 'kitchen',
      after: 'dining',
      openings: [Opening.doorway(7.5, 8.5)],
    ),
    WallPlan(
      7.9,
      _row + _t,
      7.9,
      depth - _t,
      before: 'dining',
      after: 'entrance',
      openings: [Opening.doorway(7.5, 8.5)],
    ),
    WallPlan(
      width,
      _row + _t,
      width,
      depth - _t,
      before: 'entrance',
      kind: WallKind.outer,
      openings: [Opening.doorway(6.1, 7.1)],
    ),
  ];

  static const doors = [
    DoorPlan(
      room: 'entrance',
      deviceKey: 'entrance/Main Door Lock',
      hingeX: width + _t,
      hingeY: 6.1,
      width: 1,
      outside: Side.right,
    ),
    DoorPlan(
      room: 'entrance',
      deviceKey: 'back_door/GSL D1',
      hingeX: 8.9,
      hingeY: depth + _t,
      width: 0.95,
      outside: Side.front,
    ),
  ];

  static const rooms = [
    RoomPlan(
      id: 'master_bedroom',
      floor: Bounds(_t, _t, 0, 4.8 - _t, _row - _t, wallHeight),
      color: 0xFFDCCFF0,
      label: (1.75, 2.72),
      furniture: _masterBedroom,
      spots: {
        'master_bedroom/NX Pro': DeviceSpot(
          DeviceModel.safe,
          4.68,
          1.65,
          0.62,
          faces: Side.left,
          pinZ: 1.12,
          pinX: 4.45,
        ),
        'master_bedroom/Wardrobe Lock': DeviceSpot(
          DeviceModel.cupboardLock,
          3.62,
          0.66,
          1,
          pinZ: 1.95,
          pinY: 0.4,
        ),
        'kids_bedroom/Rion': DeviceSpot(
          DeviceModel.cupboardLock,
          4.24,
          3.3,
          0.62,
          faces: Side.left,
          pinZ: 1,
          pinX: 4.45,
        ),
        'master_bedroom/Air Conditioner': DeviceSpot(
          DeviceModel.airConditioner,
          3.85,
          0.07,
          2.02,
          onWall: true,
          pinZ: 2.36,
          pinX: 4.2,
        ),
        'master_bedroom/Bedside Lamp': DeviceSpot(
          DeviceModel.tableLamp,
          0.42,
          0.4,
          0.46,
          pinZ: 1.02,
        ),
        'master_bedroom/Smart Curtains': DeviceSpot(
          DeviceModel.curtains,
          1.6,
          0.07,
          0.6,
          onWall: true,
          pinZ: 2.2,
        ),
      },
    ),
    RoomPlan(
      id: 'living_room',
      floor: Bounds(4.8 + _t, _t, 0, 9.7 - _t, _row - _t, wallHeight),
      color: 0xFFCDE7C6,
      label: (6.4, 3.95),
      furniture: _livingRoom,
      spots: {
        'living_room/Ceiling Lights': DeviceSpot(
          DeviceModel.pendant,
          7.4,
          1.75,
          1.95,
          pinZ: 2.2,
        ),
        'living_room/Smart TV': DeviceSpot(
          DeviceModel.tv,
          7.4,
          0.16,
          0.47,
          pinZ: 1.62,
        ),
        'living_room/Air Conditioner': DeviceSpot(
          DeviceModel.airConditioner,
          7.4,
          0.07,
          2,
          onWall: true,
          pinZ: 2.32,
          pinX: 6.55,
        ),
        'living_room/Smart Speaker': DeviceSpot(
          DeviceModel.speaker,
          8.85,
          0.2,
          0,
          pinZ: 1,
          pinY: 0.35,
        ),
      },
    ),
    RoomPlan(
      id: 'balcony',
      floor: Bounds(9.7 + _t, _t, 0, width - _t, _row - _t, wallHeight),
      color: 0xFFE9D3BC,
      label: (11.05, 3.9),
      furniture: _balcony,
      spots: {
        'balcony/Outdoor Camera': DeviceSpot(
          DeviceModel.postCamera,
          12.12,
          0.3,
          0,
          faces: Side.left,
          pinZ: 2.12,
        ),
        'balcony/Garden Lights': DeviceSpot(
          DeviceModel.gardenLights,
          11.5,
          0.3,
          0,
          pinZ: 0.7,
        ),
      },
    ),
    RoomPlan(
      id: 'kitchen',
      floor: Bounds(_t, _row + _t, 0, 3.9 - _t, depth - _t, wallHeight),
      color: 0xFFF9E2A6,
      label: (1.95, 8.25),
      furniture: _kitchen,
      spots: {
        'kitchen/Refrigerator': DeviceSpot(
          DeviceModel.fridge,
          3.4,
          4.82,
          0,
          pinZ: 1.9,
          pinY: 5.1,
        ),
        'kitchen/Gas Leak Sensor': DeviceSpot(
          DeviceModel.sensor,
          0.62,
          4.8,
          1.02,
          pinZ: 1.24,
          pinY: 4.9,
        ),
        'kitchen/Chimney': DeviceSpot(
          DeviceModel.chimney,
          1.75,
          4.78,
          1.5,
          pinZ: 2.3,
          pinY: 4.95,
        ),
      },
    ),
    RoomPlan(
      id: 'dining',
      floor: Bounds(3.9 + _t, _row + _t, 0, 7.9 - _t, depth - _t, wallHeight),
      color: 0xFFBFDCF3,
      label: (5.9, 8.4),
      furniture: _dining,
      spots: {
        'dining/Pendant Lights': DeviceSpot(
          DeviceModel.pendant,
          5.9,
          6.65,
          1.75,
          pinZ: 2,
        ),
        'dining/Air Purifier': DeviceSpot(
          DeviceModel.purifier,
          7.55,
          5.1,
          0,
          pinZ: 0.85,
        ),
      },
    ),
    RoomPlan(
      id: 'entrance',
      floor: Bounds(7.9 + _t, _row + _t, 0, width - _t, depth - _t, wallHeight),
      color: 0xFFF5CCDE,
      label: (9.75, 7.5),
      furniture: _entrance,
      spots: {
        'entrance/Main Door Lock': DeviceSpot(
          DeviceModel.doorLock,
          width,
          6.95,
          1,
          faces: Side.left,
          pinZ: 1.55,
        ),
        'entrance/VDP': DeviceSpot(
          DeviceModel.doorPhone,
          12.33,
          5.75,
          1.15,
          faces: Side.left,
          onWall: true,
          pinZ: 1.6,
        ),
        'entrance/Entrance Camera': DeviceSpot(
          DeviceModel.camera,
          12.33,
          7.75,
          2,
          faces: Side.left,
          onWall: true,
          pinZ: 2.28,
          pinX: 12.2,
        ),
        'entrance/Foyer Lights': DeviceSpot(
          DeviceModel.pendant,
          10.3,
          6.55,
          1.95,
          pinZ: 2.2,
        ),
        'entrance/Motion Sensor': DeviceSpot(
          DeviceModel.sensor,
          12.33,
          5.02,
          1.9,
          faces: Side.left,
          onWall: true,
          pinZ: 2.12,
        ),
        'back_door/GSL D1': DeviceSpot(
          DeviceModel.doorLock,
          9.72,
          depth,
          1,
          pinZ: 1.55,
        ),
        'back_door/Eve Pro 4G Mini-PT': DeviceSpot(
          DeviceModel.postCamera,
          10.3,
          8.72,
          0,
          pinZ: 2.12,
        ),
      },
    ),
  ];
}

// --------------------------------------------------------------- furniture

const _wood = 0xFFE3C7A6;
const _darkWood = 0xFFC9A581;
const _white = 0xFFFFFFFF;
const _linen = 0xFFF7F2FA;
const _grey = 0xFFD8D3DE;
const _steel = 0xFFC7CBD4;
const _leaf = 0xFF7DBE86;
const _leafLight = 0xFF9AD19F;

Prism _box(
  double x0,
  double y0,
  double x1,
  double y1,
  double z0,
  double z1,
  int color,
) => Prism.box(x0, y0, x1, y1, z0, z1, color);

List<Prism> _plant(double x, double y, [double scale = 1]) => [
  Prism.round(x, y, 0.15 * scale, 0, 0.3 * scale, _white),
  Prism.round(x, y, 0.25 * scale, 0.3 * scale, 0.55 * scale, _leaf, sides: 7),
  Prism.round(
    x,
    y,
    0.17 * scale,
    0.55 * scale,
    0.8 * scale,
    _leafLight,
    sides: 7,
  ),
];

List<Prism> _chair(double x, double y, Side back, int color) {
  const r = 0.2;
  final seat = switch (back) {
    Side.back => _box(x - r, y - r + 0.06, x + r, y + r, 0, 0.44, color),
    Side.front => _box(x - r, y - r, x + r, y + r - 0.06, 0, 0.44, color),
    Side.left => _box(x - r + 0.06, y - r, x + r, y + r, 0, 0.44, color),
    Side.right => _box(x - r, y - r, x + r - 0.06, y + r, 0, 0.44, color),
  };
  final rest = switch (back) {
    Side.back => _box(x - r, y - r, x + r, y - r + 0.06, 0, 0.85, color),
    Side.front => _box(x - r, y + r - 0.06, x + r, y + r, 0, 0.85, color),
    Side.left => _box(x - r, y - r, x - r + 0.06, y + r, 0, 0.85, color),
    Side.right => _box(x + r - 0.06, y - r, x + r, y + r, 0, 0.85, color),
  };
  return [seat, rest];
}

List<Prism> _masterBedroom() => [
  // The rug, then the bed under the window.
  _box(0.45, 1.5, 2.9, 3, 0, 0.012, 0xFFEDE5F8),
  _box(0.8, 0.13, 2.6, 0.18, 0, 0.95, _darkWood),
  _box(0.8, 0.18, 2.6, 2.25, 0.012, 0.28, _wood),
  _box(0.82, 0.18, 2.58, 0.85, 0.28, 0.48, _linen),
  _box(0.8, 0.85, 2.6, 2.27, 0.28, 0.54, 0xFFB79BDD),
  _box(0.95, 0.24, 1.6, 0.62, 0.48, 0.6, _white),
  _box(1.8, 0.24, 2.45, 0.62, 0.48, 0.6, _white),
  _box(0.2, 0.18, 0.64, 0.62, 0, 0.46, _wood),
  // Wardrobe.
  _box(3, 0.1, 4.66, 0.66, 0, 1.86, _white),
  _box(3.82, 0.66, 3.84, 0.67, 0.05, 1.8, _grey),
  // The console under the safe, and the kids' chest.
  _box(4.2, 1.15, 4.7, 2.15, 0, 0.62, _wood),
  _box(4.24, 2.75, 4.7, 3.85, 0, 0.92, 0xFFF3DCE8),
  _box(4.225, 2.8, 4.24, 3.8, 0.45, 0.47, _grey),
  ..._plant(0.4, 4.25, 0.9),
];

List<Prism> _livingRoom() => [
  _box(6.0, 1.15, 8.8, 3.35, 0, 0.012, 0xFFE7F4E2),
  // Under the television.
  _box(6.35, 0.1, 8.45, 0.5, 0, 0.47, _wood),
  // Sofa, its back to the front of the house.
  _box(6.35, 2.55, 8.45, 3.2, 0.012, 0.42, 0xFF8FB98A),
  _box(6.15, 3.2, 8.65, 3.4, 0.012, 0.78, 0xFF7FAC7B),
  _box(6.15, 2.55, 6.35, 3.2, 0.012, 0.58, 0xFF7FAC7B),
  _box(8.45, 2.55, 8.65, 3.2, 0.012, 0.58, 0xFF7FAC7B),
  _box(6.45, 3.02, 6.95, 3.18, 0.42, 0.72, 0xFFF9E2A6),
  _box(7.85, 3.02, 8.35, 3.18, 0.42, 0.72, _linen),
  // Coffee table.
  _box(6.9, 1.6, 7.9, 2.1, 0.3, 0.36, _wood),
  _box(7.0, 1.7, 7.8, 2.0, 0.012, 0.3, _darkWood),
  // Armchair.
  _box(5.25, 1.6, 5.85, 2.25, 0, 0.4, 0xFFF1C9A5),
  _box(5.07, 1.55, 5.25, 2.3, 0, 0.78, 0xFFE9BC94),
  ..._plant(5.2, 0.45, 1.25),
  ..._plant(9.3, 0.42, 1.1),
];

List<Prism> _balcony() => [
  for (var y = 0.45; y < 4.6; y += 0.5)
    _box(9.78, y, 12.3, y + 0.025, 0, 0.004, 0xFFD5B898),
  ..._chair(10.35, 1.5, Side.left, _white),
  ..._chair(11.75, 1.5, Side.right, _white),
  Prism.round(11.05, 1.5, 0.05, 0.004, 0.55, _grey, sides: 8),
  Prism.round(11.05, 1.5, 0.34, 0.55, 0.6, _white, sides: 16),
  // Planter along the railing.
  _box(10.0, 0.12, 11.0, 0.42, 0.004, 0.34, _white),
  _box(10.05, 0.16, 10.95, 0.38, 0.34, 0.62, _leaf),
  ..._plant(12, 3.2, 1.2),
];

List<Prism> _kitchen() => [
  // Counter, worktop, hob and splashback.
  _box(0.1, 4.82, 2.95, 5.42, 0, 0.88, _white),
  _box(0.08, 4.82, 2.97, 5.45, 0.88, 0.94, _wood),
  _box(1.35, 4.9, 2.15, 5.38, 0.94, 0.955, 0xFF5B5563),
  Prism.round(1.57, 5.14, 0.11, 0.955, 0.965, 0xFF8B8494),
  Prism.round(1.93, 5.14, 0.11, 0.955, 0.965, 0xFF8B8494),
  _box(1.35, 4.77, 2.15, 4.8, 0.94, 1.5, _steel),
  _box(2.4, 4.95, 2.85, 5.3, 0.94, 0.955, _steel),
  // Island with its stools.
  _box(1.1, 6.45, 2.8, 7.15, 0, 0.88, _white),
  _box(1.0, 6.35, 2.9, 7.25, 0.88, 0.94, _wood),
  for (final x in [1.45, 1.95, 2.45]) ...[
    Prism.round(x, 7.5, 0.04, 0, 0.6, _steel, sides: 6),
    Prism.round(x, 7.5, 0.16, 0.6, 0.66, 0xFFF0B95B),
  ],
  Prism.round(1.4, 6.8, 0.15, 0.94, 1.02, 0xFFF3B08E),
];

List<Prism> _dining() => [
  _box(4.45, 5.65, 7.35, 7.75, 0, 0.012, 0xFFDCECF9),
  _box(4.95, 6.2, 6.85, 7.1, 0.7, 0.76, _wood),
  _box(5.7, 6.5, 6.1, 6.8, 0.012, 0.7, _darkWood),
  Prism.round(5.9, 6.65, 0.14, 0.76, 0.94, _leafLight, sides: 8),
  for (final x in [5.35, 6.45]) ...[
    ..._chair(x, 5.85, Side.back, _white),
    ..._chair(x, 7.45, Side.front, _white),
  ],
  ..._chair(4.55, 6.65, Side.left, _white),
  ..._chair(7.2, 6.65, Side.right, _white),
  // Sideboard.
  _box(4.95, 4.82, 6.5, 5.18, 0, 0.72, _wood),
  Prism.round(5.3, 5, 0.09, 0.72, 0.98, 0xFFB79BDD),
];

List<Prism> _entrance() => [
  _box(11.2, 5.95, 12.25, 7.25, 0, 0.012, 0xFFE8A9C4),
  // Shoe cabinet and mirror shelf.
  _box(8.15, 4.82, 9.85, 5.17, 0, 0.82, _wood),
  Prism.round(8.5, 5, 0.1, 0.82, 1.1, 0xFFF9E2A6),
  _box(9.2, 4.9, 9.65, 5.1, 0.82, 0.94, _linen),
  // Bench by the wall.
  _box(8.05, 5.9, 8.45, 7.2, 0, 0.42, _white),
  _box(8.05, 5.9, 8.45, 7.2, 0.42, 0.5, 0xFFD991B4),
  ..._plant(11.95, 8.6, 1.35),
];
