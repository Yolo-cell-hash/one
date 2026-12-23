import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/home3d/device_models.dart';
import 'package:godrej_one_sdk/home3d/floor_plan.dart';
import 'package:godrej_one_sdk/home3d/house_painter.dart';
import 'package:godrej_one_sdk/models/home_device.dart';
import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';

/// One of the resident's devices, with its place in the 3D home.
class PlacedDevice {
  const PlacedDevice._({
    required this.space,
    required this.device,
    required this.name,
    required this.spot,
    this.card,
  });

  /// The space it belongs to, which may be an unlisted one ("Back door")
  /// inside the listed room it's drawn in.
  final Space space;
  final SpaceDevice device;

  /// The name the resident knows it by.
  final String name;
  final DeviceSpot spot;

  /// Its card on Home, for the devices that have one.
  final HomeDevice? card;

  String get id => space.deviceKeyOf(device);

  /// The room it's drawn in.
  String get room => space.listedId;

  /// "Main door", "Kids bedroom", or just its room.
  String get location =>
      space.partOf != null ? space.label : device.place ?? space.label;

  DeviceHealth get health => card?.health ?? DeviceHealth.ok;
  bool get isOffline => health == DeviceHealth.offline;
  bool get isLock => device.kind == DeviceKind.lock;
  bool get isLight => device.kind == DeviceKind.light;
  bool get hasSwitch => switch (device.kind) {
    DeviceKind.light || DeviceKind.appliance || DeviceKind.sensor => true,
    _ => false,
  };

  /// What's wrong with it, if anything.
  String? get alert =>
      health == DeviceHealth.ok ? null : card!.alertFor(name).trim();

  IconData iconIn(DeviceStates states) => switch (device.kind) {
    DeviceKind.lock =>
      states.isUnlocked(id) ? Icons.lock_open_rounded : Icons.lock_rounded,
    DeviceKind.camera => Icons.videocam_rounded,
    DeviceKind.doorbell => Icons.doorbell_rounded,
    _ => device.icon!,
  };

  /// What it's doing, in a word or two.
  String statusIn(DeviceStates states) {
    if (device.comingSoon) return 'Coming soon';
    if (isOffline) return 'Offline';
    final on = states.isOn(id);
    return switch (device.kind) {
      DeviceKind.lock => states.isUnlocked(id) ? 'Unlocked' : 'Locked',
      DeviceKind.camera || DeviceKind.doorbell => 'Live',
      DeviceKind.sensor => on ? 'Armed' : 'Disarmed',
      DeviceKind.light =>
        on ? 'On · ${(states.brightness(id) * 100).round()}%' : 'Off',
      DeviceKind.appliance => on ? 'On' : 'Off',
    };
  }

  HouseDevice inHouse(DeviceStates states) {
    final on = !isOffline && !device.comingSoon && states.isOn(id);
    final open = states.isUnlocked(id);
    return HouseDevice(
      id: id,
      room: room,
      label: '$name, ${statusIn(states)}',
      icon: iconIn(states),
      spot: spot,
      tone: isOffline || device.comingSoon
          ? PinTone.unavailable
          : open
          ? PinTone.open
          : health == DeviceHealth.warning
          ? PinTone.warning
          : on
          ? PinTone.active
          : PinTone.idle,
      look: DeviceLook(
        on: on ? 1 : 0,
        // The dimmest light still shows that it's on.
        level: on ? 0.15 + 0.85 * states.brightness(id) : 0,
        open: open ? 1 : 0,
      ),
    );
  }
}

/// The rooms of the 3D home: the listed spaces that have a place in it.
List<HouseRoom> get houseRooms => [
  for (final space in listedSpaces)
    if (FloorPlan.room(space.id) case final plan?)
      HouseRoom(plan: plan, name: space.label),
];

/// Every device still on the account, under the resident's names for them.
List<PlacedDevice> placedDevices(ProfileStore store) {
  final unplaced = <String, int>{};
  return [
    for (final space in demoSpaces)
      if (FloorPlan.room(space.listedId) case final room?)
        for (final device in space.devices)
          if (device.trailDeviceId == null ||
              !store.isRemoved(device.trailDeviceId!))
            PlacedDevice._(
              space: space,
              device: device,
              name: switch (device.trailDeviceId) {
                final id? => store.deviceName(id) ?? device.cardTitle,
                null => device.cardTitle,
              },
              spot:
                  room.spots[space.deviceKeyOf(device)] ??
                  room.spareSpot(
                    unplaced.update(room.id, (n) => n + 1, ifAbsent: () => 0),
                  ),
              card: HomeDevice.demo
                  .where((card) => card.id == device.trailDeviceId)
                  .firstOrNull,
            ),
  ];
}
