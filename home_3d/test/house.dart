import 'package:flutter/material.dart';
import 'package:home_3d/home_3d.dart';

/// A small house made from its rooms alone, with an L-shaped outside, a
/// balcony, a wall shared by three rooms, and devices placed every way there
/// is.
final testHouse = FloorPlan.fromRooms(
  [
    RoomPlan.rect(
      id: 'living',
      name: 'Living room',
      left: 0,
      back: 0,
      width: 5,
      depth: 6,
      color: 0xFFCDE7C6,
      furniture: _living,
      spots: const {
        'tv': DeviceSpot(DeviceModel.tv, 2.5, 0.2, 0.47),
        'lamp': DeviceSpot(DeviceModel.pendant, 2.5, 3, 1.95),
      },
    ),
    RoomPlan.rect(
      id: 'bedroom',
      name: 'Bedroom',
      left: 5,
      back: 0,
      width: 4,
      depth: 3.3,
      color: 0xFFDCCFF0,
    ),
    RoomPlan.rect(
      id: 'hall',
      name: 'Hall',
      left: 5,
      back: 3.3,
      width: 4,
      depth: 2.7,
      color: 0xFFF5CCDE,
    ),
    RoomPlan.rect(
      id: 'balcony',
      name: 'Balcony',
      left: 0,
      back: 6,
      width: 5,
      depth: 2,
      color: 0xFFE9D3BC,
      isOutdoors: true,
    ),
  ],
  doorways: const [
    ('living', 'hall'),
    ('living', 'balcony'),
    ('hall', 'bedroom'),
  ],
  entrances: const [
    EntranceDoor(room: 'hall', side: Side.front, lockId: 'door'),
  ],
);

List<Prism> _living() => [
  Prism.box(1, 1.8, 4, 4.4, 0, 0.012, 0xFFE7F4E2),
  Prism.box(1.6, 0.1, 3.4, 0.5, 0, 0.47, 0xFFE3C7A6),
  Prism.box(1.6, 3.6, 3.4, 4.3, 0.012, 0.42, 0xFF8FB98A),
  ...plant(0.5, 0.5),
  ...chair(4.3, 2.6, Side.right),
];

/// A robot vacuum: a shape the package doesn't have.
List<Prism> _vacuum(ModelKit kit, DeviceLook look) => [
  kit.round(0, 0, 0.18, 0, 0.09, 0xFFFFFFFF),
  kit.box(
    -0.05,
    -0.05,
    0.05,
    0.05,
    0.09,
    0.1,
    mix(0xFF9B95A1, kit.accent, look.on),
  ),
];

const testDevices = [
  HouseDevice(id: 'tv', room: 'living', label: 'TV, on', icon: Icons.tv),
  HouseDevice(id: 'lamp', room: 'living', label: 'Lamp, on', icon: Icons.light),
  HouseDevice(
    id: 'door',
    room: 'hall',
    label: 'Front door, locked',
    icon: Icons.lock,
  ),
  HouseDevice(
    id: 'vacuum',
    room: 'bedroom',
    label: 'Vacuum, off',
    icon: Icons.cleaning_services,
    tone: PinTone.idle,
    look: DeviceLook(on: 0),
    spot: DeviceSpot.custom(_vacuum, 7, 1.5, 0, pinZ: 0.3, lightReach: 1),
  ),
  HouseDevice(id: 'new', room: 'bedroom', label: 'New', icon: Icons.add),
];
