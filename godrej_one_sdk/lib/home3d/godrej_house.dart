import 'package:flutter/painting.dart';

import 'package:home_3d/home_3d.dart';

/// The home the app shows in 3D: an example, with a room for each listed
/// space, by its id. Devices go by `Space.deviceKeyOf`.
const godrejHouse = FloorPlan(
  width: _width,
  depth: _depth,
  wallHeight: _wallHeight,
  walls: _walls,
  doors: _doors,
  rooms: _rooms,
);

const _brand = Color(0xFF810055);

const godrejHomeTheme = Home3DTheme(
  accent: _brand,
  labelStyle: TextStyle(
    fontFamily: 'GEG',
    package: 'godrej_one_sdk',
    fontWeight: FontWeight.w700,
    color: Color(0xFF4A2B45),
  ),
  pins: {
    PinTone.idle: PinColors(
      fill: Color(0xFFFFFFFF),
      glyph: _brand,
      rim: Color(0xFFB98AA8),
    ),
  },
);

// Where the inner walls run.
const _width = 12.4, _depth = 9.0, _wallHeight = 2.4;
const _row = 4.7;
const _t = WallPlan.thickness / 2;

const _walls = [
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
  WallPlan(9.7 + _t, 0, _width, 0, after: 'balcony', kind: WallKind.railing),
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
    _width + _t,
    _row,
    before: 'balcony',
    after: 'entrance',
    openings: [Opening.window(10.2, 11.7)],
  ),
  // Along the front.
  WallPlan(
    -_t,
    _depth,
    3.9,
    _depth,
    before: 'kitchen',
    kind: WallKind.outer,
    openings: [Opening.window(1.1, 2.7)],
  ),
  WallPlan(
    3.9,
    _depth,
    7.9,
    _depth,
    before: 'dining',
    kind: WallKind.outer,
    openings: [Opening.window(4.9, 6.9)],
  ),
  WallPlan(
    7.9,
    _depth,
    _width + _t,
    _depth,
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
    _depth - _t,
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
    _width,
    0,
    _width,
    _row - _t,
    before: 'balcony',
    kind: WallKind.railing,
  ),
  WallPlan(
    3.9,
    _row + _t,
    3.9,
    _depth - _t,
    before: 'kitchen',
    after: 'dining',
    openings: [Opening.doorway(7.5, 8.5)],
  ),
  WallPlan(
    7.9,
    _row + _t,
    7.9,
    _depth - _t,
    before: 'dining',
    after: 'entrance',
    openings: [Opening.doorway(7.5, 8.5)],
  ),
  WallPlan(
    _width,
    _row + _t,
    _width,
    _depth - _t,
    before: 'entrance',
    kind: WallKind.outer,
    openings: [Opening.doorway(6.1, 7.1)],
  ),
];

const _doors = [
  DoorPlan(
    room: 'entrance',
    deviceId: 'entrance/Main Door Lock',
    hingeX: _width + _t,
    hingeY: 6.1,
    width: 1,
    outside: Side.right,
  ),
  DoorPlan(
    room: 'entrance',
    deviceId: 'back_door/GSL D1',
    hingeX: 8.9,
    hingeY: _depth + _t,
    width: 0.95,
    outside: Side.front,
  ),
];

const _rooms = [
  RoomPlan(
    id: 'master_bedroom',
    name: 'Master bedroom',
    floor: Bounds(_t, _t, 0, 4.8 - _t, _row - _t, _wallHeight),
    color: 0xFFDCCFF0,
    label: Offset(1.75, 2.72),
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
    name: 'Living room',
    floor: Bounds(4.8 + _t, _t, 0, 9.7 - _t, _row - _t, _wallHeight),
    color: 0xFFCDE7C6,
    label: Offset(6.4, 3.95),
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
    name: 'Balcony',
    floor: Bounds(9.7 + _t, _t, 0, _width - _t, _row - _t, _wallHeight),
    color: 0xFFE9D3BC,
    label: Offset(11.05, 3.9),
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
    name: 'Kitchen',
    floor: Bounds(_t, _row + _t, 0, 3.9 - _t, _depth - _t, _wallHeight),
    color: 0xFFF9E2A6,
    label: Offset(1.95, 8.25),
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
    name: 'Dining',
    floor: Bounds(3.9 + _t, _row + _t, 0, 7.9 - _t, _depth - _t, _wallHeight),
    color: 0xFFBFDCF3,
    label: Offset(5.9, 8.4),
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
    name: 'Entrance',
    floor: Bounds(
      7.9 + _t,
      _row + _t,
      0,
      _width - _t,
      _depth - _t,
      _wallHeight,
    ),
    color: 0xFFF5CCDE,
    label: Offset(9.75, 7.5),
    furniture: _entrance,
    spots: {
      'entrance/Main Door Lock': DeviceSpot(
        DeviceModel.doorLock,
        _width,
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
        _depth,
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
  ...plant(0.4, 4.25, 0.9),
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
  ...plant(5.2, 0.45, 1.25),
  ...plant(9.3, 0.42, 1.1),
];

List<Prism> _balcony() => [
  for (var y = 0.45; y < 4.6; y += 0.5)
    _box(9.78, y, 12.3, y + 0.025, 0, 0.004, 0xFFD5B898),
  ...chair(10.35, 1.5, Side.left, _white),
  ...chair(11.75, 1.5, Side.right, _white),
  Prism.round(11.05, 1.5, 0.05, 0.004, 0.55, _grey, sides: 8),
  Prism.round(11.05, 1.5, 0.34, 0.55, 0.6, _white, sides: 16),
  // Planter along the railing.
  _box(10.0, 0.12, 11.0, 0.42, 0.004, 0.34, _white),
  _box(10.05, 0.16, 10.95, 0.38, 0.34, 0.62, _leaf),
  ...plant(12, 3.2, 1.2),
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
    ...chair(x, 5.85, Side.back, _white),
    ...chair(x, 7.45, Side.front, _white),
  ],
  ...chair(4.55, 6.65, Side.left, _white),
  ...chair(7.2, 6.65, Side.right, _white),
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
  ...plant(11.95, 8.6, 1.35),
];
