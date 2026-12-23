import 'package:flutter/widgets.dart';

import 'package:home_3d/src/device_models.dart';
import 'package:home_3d/src/floor_plan.dart';

/// How a device's pin looks. The colours are in `Home3DTheme`.
enum PinTone {
  /// On, armed or locked: the accent colour.
  active,

  /// Switched off: white.
  idle,

  /// An open lock: green.
  open,

  /// Needs attention, e.g. a low battery: amber.
  warning,

  /// Can't be reached, or not supported yet: grey.
  unavailable,
}

/// A device, as it is right now. Make new ones whenever something changes;
/// the view glides from the old look to the new one.
class HouseDevice {
  const HouseDevice({
    required this.id,
    required this.room,
    required this.label,
    required this.icon,
    this.spot,
    this.tone = PinTone.active,
    this.look = const DeviceLook(),
  });

  /// Your own id for it, unique in the house.
  final String id;

  /// The id of the [RoomPlan] it's in. A device in a room the house doesn't
  /// have isn't shown.
  final String room;

  /// For screen readers — "Smart TV, on".
  final String label;

  /// On its pin.
  final IconData icon;

  /// Where it is and what it looks like. Without one it takes the place its
  /// room has for its [id], or its door's; failing that it stands as a plain
  /// box at the front of the room.
  final DeviceSpot? spot;
  final PinTone tone;
  final DeviceLook look;

  HouseDevice _at(DeviceSpot spot) => HouseDevice(
    id: id,
    room: room,
    label: label,
    icon: icon,
    spot: spot,
    tone: tone,
    look: look,
  );
}

/// [devices], each with a place in [house].
List<HouseDevice> placeDevices(FloorPlan house, List<HouseDevice> devices) {
  final unplaced = <String, int>{};
  return [
    for (final device in devices)
      if (house.room(device.room) case final room?)
        device._at(
          device.spot ??
              room.spots[device.id] ??
              house.doors
                  .where((door) => door.deviceId == device.id)
                  .firstOrNull
                  ?.lockSpot ??
              room.spareSpot(
                unplaced.update(room.id, (n) => n + 1, ifAbsent: () => 0),
              ),
        ),
  ];
}
