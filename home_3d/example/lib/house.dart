import 'package:home_3d/home_3d.dart';

/// The house. In metres, from its back left corner: `left` and `back` say
/// where a room starts, and the walls follow from that.
final house = FloorPlan.fromRooms(
  [
    RoomPlan.rect(
      id: 'living',
      name: 'Living room',
      left: 0,
      back: 0,
      width: 5,
      depth: 5,
      color: 0xFFCDE7C6,
      furniture: _living,
      spots: const {
        'tv': DeviceSpot(DeviceModel.tv, 2.5, 0.2, 0.47),
        'lamp': DeviceSpot(DeviceModel.pendant, 2.5, 2.4, 1.95),
      },
    ),
    RoomPlan.rect(
      id: 'bedroom',
      name: 'Bedroom',
      left: 5,
      back: 0,
      width: 4,
      depth: 3,
      color: 0xFFDCCFF0,
      furniture: _bedroom,
      spots: const {
        'vacuum': DeviceSpot.custom(_vacuum, 8.3, 2.3, 0, pinZ: 0.3),
      },
    ),
    RoomPlan.rect(
      id: 'hall',
      name: 'Hall',
      left: 5,
      back: 3,
      width: 4,
      depth: 2,
      color: 0xFFF5CCDE,
      furniture: _hall,
    ),
    RoomPlan.rect(
      id: 'terrace',
      name: 'Terrace',
      left: 0,
      back: 5,
      width: 5,
      depth: 1.8,
      color: 0xFFE9D3BC,
      furniture: _terrace,
      isOutdoors: true,
    ),
  ],
  doorways: const [
    ('living', 'hall'),
    ('living', 'terrace'),
    ('hall', 'bedroom'),
  ],
  entrances: const [
    // Swings open when the device 'front_door' is open.
    EntranceDoor(room: 'hall', side: Side.front, lockId: 'front_door'),
  ],
);

const _wood = 0xFFE3C7A6, _white = 0xFFFFFFFF;

// Boxes from (x0, y0) to (x1, y1), and from z0 up to z1. They may touch, but
// not overlap. Under 2 cm high is a rug, which lamplight falls on.

List<Prism> _living() => [
  Prism.box(1.2, 1.4, 3.8, 3.4, 0, 0.012, 0xFFE7F4E2),
  // TV unit, coffee table, and a sofa with its backrest.
  Prism.box(1.5, 0.1, 3.5, 0.5, 0, 0.47, _wood),
  Prism.box(2, 1.9, 3, 2.4, 0.012, 0.35, _wood),
  Prism.box(1.5, 3, 3.5, 3.6, 0.012, 0.42, 0xFF8FB98A),
  Prism.box(1.5, 3.6, 3.5, 3.8, 0, 0.78, 0xFF7FAC7B),
  ...plant(0.5, 0.5, 1.2),
];

List<Prism> _bedroom() => [
  Prism.box(6, 0.12, 7.6, 2.1, 0, 0.3, _wood),
  Prism.box(6, 0.12, 7.6, 0.8, 0.3, 0.48, _white),
  Prism.box(6, 0.8, 7.6, 2.1, 0.3, 0.54, 0xFFB79BDD),
  ...plant(8.5, 0.5),
];

List<Prism> _hall() => [Prism.box(8.4, 3.3, 8.8, 4.3, 0, 0.8, _wood)];

List<Prism> _terrace() => [
  ...chair(1.6, 5.9, Side.left),
  ...chair(3.2, 5.9, Side.right),
  Prism.round(2.4, 5.9, 0.35, 0, 0.6, _white),
];

/// A device of our own design: a robot vacuum, its light in the accent
/// colour while it's on.
List<Prism> _vacuum(ModelKit kit, DeviceLook look) => [
  kit.round(0, 0, 0.2, 0, 0.1, _white, sides: 20),
  kit.round(0, 0, 0.07, 0.1, 0.12, mix(0xFF9B95A1, kit.accent, look.on)),
];
