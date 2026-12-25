import 'package:flutter/material.dart';

const _green = Color(0xFF3FBF3F);
const _red = Color(0xFFEF4444);
const _amber = Color(0xFFF5A524);

/// What a device is, which decides the controls on its page: a lock gets
/// hold-to-unlock and user management, cameras get a live view, lights a
/// power switch and brightness, and so on.
enum DeviceKind { lock, doorbell, camera, light, appliance, sensor }

/// One reading in a device page's status card — "Battery · Critical".
class DeviceStat {
  const DeviceStat({
    required this.label,
    required this.icon,
    required this.value,
    this.dot,
  });

  final String label;
  final IconData icon;
  final String value;

  /// Status dot before [value]; none when null.
  final Color? dot;
}

/// A tile under a lock's unlock button — "Device Vitals", "Gateway" — that
/// opens a sheet of its [details], or says it's coming soon without any.
class DeviceInfoCard {
  const DeviceInfoCard({
    required this.title,
    this.glyph,
    this.icon,
    this.battery,
    this.details = const [],
    this.image,
    this.note,
  }) : assert(glyph != null || icon != null || battery != null);

  final String title;

  /// The tile's glyph: one of the design's icons, by its name in
  /// `images/svgs`; a Material icon; or a battery filled this far, 0 to 1.
  final String? glyph;
  final IconData? icon;
  final double? battery;

  /// The sheet's readings.
  final List<DeviceStat> details;

  /// A product shot over the sheet's readings.
  final String? image;

  /// A line under the readings in the sheet.
  final String? note;
}

/// A device shown on a space's page.
class SpaceDevice {
  const SpaceDevice({
    required this.name,
    required this.kind,
    String? cardTitle,
    String? pageTitle,
    this.place,
    this.image,
    this.icon,
    this.imageWidthFactor = 0.4,
    this.imageHeightFactor = 0.75,
    List<DeviceStat>? stats,
    this.trailDeviceId,
    this.userCount = 0,
    this.infoCards = const [],
    this.lockerStyle = false,
    this.alwaysOn = false,
    this.backdrop,
    this.feed,
  }) : assert(image != null || icon != null),
       assert(
         (kind != DeviceKind.camera && kind != DeviceKind.doorbell) ||
             feed != null,
       ),
       cardTitle = cardTitle ?? name,
       pageTitle = pageTitle ?? cardTitle ?? name,
       customStats = stats;

  final String name;

  /// The product's name, and where it's fitted, on its card in the room.
  final String cardTitle;

  /// The product's name at the top of its own page, which has room to spell
  /// it out.
  final String pageTitle;
  final String? place;
  final DeviceKind kind;

  /// Product shot, drawn on the card's right side, at most this much of its
  /// width and height…
  final String? image;
  final double imageWidthFactor;
  final double imageHeightFactor;

  /// …or, for devices without one, a glyph.
  final IconData? icon;

  /// Id of the matching device in Activity Trail; shows the "Activity
  /// Trail" shortcut on the device page when set.
  final String? trailDeviceId;

  /// People with access to a lock, a camera or a video door phone.
  final int userCount;

  /// Tiles under a lock's unlock button, over "Manage User".
  final List<DeviceInfoCard> infoCards;

  /// A locker (NX Pro), opened with an OTP: its page has no unlock button.
  /// In the 3D home it's held to unlock and tapped to lock, with no
  /// auto-lock.
  final bool lockerStyle;

  /// Left alone by its room's master switch, like a refrigerator.
  final bool alwaysOn;

  /// A photo of the device itself, shown behind its page in place of the
  /// room's, until the resident gives either one a photo of their own.
  final String? backdrop;

  /// A camera's or a video door phone's picture: a still, until they stream.
  final String? feed;

  /// Readings specific to this device; `null` uses [kind]'s defaults.
  final List<DeviceStat>? customStats;

  /// The status card's readings — [customStats], or sensible defaults for
  /// the device's [kind]. Locks and cameras have no such card.
  List<DeviceStat> get stats => customStats ?? _defaultStats[kind] ?? const [];

  static const Map<DeviceKind, List<DeviceStat>> _defaultStats = {
    DeviceKind.light: [
      DeviceStat(
        label: 'Status',
        icon: Icons.wifi,
        value: 'Online',
        dot: _green,
      ),
      DeviceStat(label: 'Tone', icon: Icons.wb_sunny_outlined, value: 'Warm'),
      DeviceStat(label: 'Today', icon: Icons.bolt_outlined, value: '0.4 kWh'),
    ],
    DeviceKind.appliance: [
      DeviceStat(
        label: 'Status',
        icon: Icons.wifi,
        value: 'Online',
        dot: _green,
      ),
      DeviceStat(label: 'Mode', icon: Icons.tune, value: 'Auto'),
      DeviceStat(label: 'Today', icon: Icons.bolt_outlined, value: '1.2 kWh'),
    ],
    DeviceKind.sensor: [
      DeviceStat(
        label: 'Status',
        icon: Icons.wifi,
        value: 'Online',
        dot: _green,
      ),
      DeviceStat(
        label: 'Battery',
        icon: Icons.battery_5_bar_outlined,
        value: '88%',
        dot: _green,
      ),
      DeviceStat(label: 'Last alert', icon: Icons.history, value: 'None'),
    ],
  };
}

/// A room in the home: its tile on My Spaces, and its own page.
class Space {
  const Space({
    required this.id,
    required this.label,
    required this.image,
    this.thumbnail,
    this.partOf,
    this.devices = const [],
  });

  final String id;
  final String label;

  /// Room photo, full-bleed behind the room's page and its devices' pages.
  final String image;

  /// The photo on the room's card on My Spaces; a room without one isn't
  /// listed there, but its devices still open from Home and Devices.
  final String? thumbnail;

  /// The id of the listed space an unlisted one belongs to: it shares that
  /// room's photo, and counts as that room in the Activity Trail's filter.
  final String? partOf;
  final List<SpaceDevice> devices;

  /// The room on My Spaces this is, or is part of.
  String get listedId => partOf ?? id;

  /// Names [device] across the app: the resident's own photo of it, and its
  /// state in `DeviceStates`, are kept under this. Rooms go by their id.
  String deviceKeyOf(SpaceDevice device) => '$id/${device.name}';

  /// The devices the room's master switch turns on and off: its lights and
  /// appliances, never a lock, a camera or a sensor.
  Iterable<String> get switchedKeys => devices
      .where(
        (d) =>
            (d.kind == DeviceKind.light || d.kind == DeviceKind.appliance) &&
            !d.alwaysOn,
      )
      .map(deviceKeyOf);
}

/// The rooms My Spaces shows, in order.
Iterable<Space> get listedSpaces =>
    demoSpaces.where((space) => space.thumbnail != null);

/// The [Space.deviceKeyOf] of every device in the listed room [id], those of
/// the unlisted spaces that belong to it included.
List<String> deviceKeysIn(String id) => [
  for (final space in demoSpaces.where((s) => s.listedId == id))
    for (final device in space.devices) space.deviceKeyOf(device),
];

/// The id of the listed room the device with this Activity Trail id is in.
String? listedSpaceOf(String trailDeviceId) => demoSpaces
    .where((s) => s.devices.any((d) => d.trailDeviceId == trailDeviceId))
    .firstOrNull
    ?.listedId;

/// Placeholder data until the spaces / devices APIs are wired up.
const List<Space> demoSpaces = [
  Space(
    id: 'entrance',
    thumbnail: 'images/spaces/entrance_img.png',
    label: 'Entrance',
    image: 'images/entrance.png',
    devices: [
      SpaceDevice(
        name: 'Main Door Lock',
        cardTitle: 'IoT 9',
        place: 'Main door',
        kind: DeviceKind.lock,
        image: 'images/devices/home/iot9.png',
        trailDeviceId: 'iot9',
        userCount: 6,
        backdrop: 'images/backdrops/front_door.jpg',
        infoCards: [
          DeviceInfoCard(
            title: 'Device Vitals',
            glyph: 'device_vitals',
            details: [
              DeviceStat(
                label: 'Door',
                icon: Icons.door_front_door_outlined,
                value: 'Closed',
                dot: _green,
              ),
              DeviceStat(
                label: 'Battery',
                icon: Icons.battery_charging_full_outlined,
                value: 'Critical',
                dot: _red,
              ),
              DeviceStat(label: 'Status', icon: Icons.bluetooth, value: 'BLE'),
            ],
            note:
                'The battery is critical. Change it soon so the lock keeps '
                'working.',
          ),
          DeviceInfoCard(
            title: 'Gateway',
            glyph: 'gateway',
            image: 'images/devices/iot9_gateway.png',
            details: [
              DeviceStat(
                label: 'Status',
                icon: Icons.wifi_off_rounded,
                value: 'Offline',
                dot: _amber,
              ),
              DeviceStat(
                label: 'Model',
                icon: Icons.router_outlined,
                value: 'IoT 9 Gateway',
              ),
              DeviceStat(
                label: 'Paired lock',
                icon: Icons.lock_outline_rounded,
                value: 'Main Door Lock',
              ),
              DeviceStat(
                label: 'Link to lock',
                icon: Icons.bluetooth,
                value: 'BLE',
              ),
              DeviceStat(
                label: 'Last seen',
                icon: Icons.history,
                value: '2 hours ago',
              ),
              DeviceStat(
                label: 'Firmware',
                icon: Icons.memory_rounded,
                value: 'v2.4.1',
              ),
            ],
            note:
                'While the gateway is offline, the lock works over '
                'Bluetooth only: remote unlock and live alerts are paused. '
                'Check it is plugged in and on Wi-Fi.',
          ),
        ],
      ),
      SpaceDevice(
        name: 'VDP',
        pageTitle: 'Video Door Phone',
        kind: DeviceKind.doorbell,
        place: 'Main door',
        image: 'images/devices/home/vdb.png',
        imageHeightFactor: 0.68,
        trailDeviceId: 'vdb',
        userCount: 6,
        backdrop: 'images/backdrops/front_porch.jpg',
        feed: 'images/cameras/front_door.jpg',
      ),
      SpaceDevice(
        name: 'Entrance Camera',
        cardTitle: 'Eve Pro 4G Bullet',
        place: 'Main door',
        kind: DeviceKind.camera,
        image: 'images/devices/home/eve_pro_4g_bullet.png',
        imageHeightFactor: 0.55,
        trailDeviceId: 'eve_bullet',
        userCount: 6,
        feed: 'images/cameras/driveway.jpg',
      ),
      SpaceDevice(
        name: 'Foyer Lights',
        kind: DeviceKind.light,
        icon: Icons.lightbulb_outline,
      ),
      SpaceDevice(
        name: 'Motion Sensor',
        kind: DeviceKind.sensor,
        icon: Icons.sensors,
      ),
    ],
  ),
  Space(
    id: 'living_room',
    thumbnail: 'images/spaces/living_room_img.png',
    label: 'Living room',
    image: 'images/living_room.png',
    devices: [
      SpaceDevice(
        name: 'Ceiling Lights',
        kind: DeviceKind.light,
        icon: Icons.light_outlined,
      ),
      SpaceDevice(name: 'Smart TV', kind: DeviceKind.appliance, icon: Icons.tv),
      SpaceDevice(
        name: 'Air Conditioner',
        kind: DeviceKind.appliance,
        icon: Icons.ac_unit,
        stats: [
          DeviceStat(
            label: 'Status',
            icon: Icons.wifi,
            value: 'Online',
            dot: _green,
          ),
          DeviceStat(label: 'Set to', icon: Icons.thermostat, value: '24° C'),
          DeviceStat(label: 'Mode', icon: Icons.ac_unit, value: 'Cool'),
        ],
      ),
      SpaceDevice(
        name: 'Smart Speaker',
        kind: DeviceKind.appliance,
        icon: Icons.speaker_outlined,
      ),
    ],
  ),
  Space(
    id: 'dining',
    thumbnail: 'images/spaces/dining_img.png',
    label: 'Dining',
    image: 'images/dining.png',
    devices: [
      SpaceDevice(
        name: 'Pendant Lights',
        kind: DeviceKind.light,
        icon: Icons.light_outlined,
      ),
      SpaceDevice(
        name: 'Air Purifier',
        kind: DeviceKind.appliance,
        icon: Icons.air,
        stats: [
          DeviceStat(
            label: 'Status',
            icon: Icons.wifi,
            value: 'Online',
            dot: _green,
          ),
          DeviceStat(label: 'AQI', icon: Icons.eco_outlined, value: '42'),
          DeviceStat(
            label: 'Filter',
            icon: Icons.filter_alt_outlined,
            value: 'Replace soon',
            dot: _amber,
          ),
        ],
      ),
    ],
  ),
  Space(
    id: 'kitchen',
    thumbnail: 'images/spaces/kitchen_img.png',
    label: 'Kitchen',
    image: 'images/kitchen.png',
    devices: [
      SpaceDevice(
        name: 'Refrigerator',
        kind: DeviceKind.appliance,
        alwaysOn: true,
        icon: Icons.kitchen_outlined,
        stats: [
          DeviceStat(
            label: 'Status',
            icon: Icons.wifi,
            value: 'Online',
            dot: _green,
          ),
          DeviceStat(label: 'Fridge', icon: Icons.thermostat, value: '4° C'),
          DeviceStat(label: 'Freezer', icon: Icons.ac_unit, value: '-18° C'),
        ],
      ),
      SpaceDevice(
        name: 'Gas Leak Sensor',
        kind: DeviceKind.sensor,
        icon: Icons.sensors,
      ),
      SpaceDevice(name: 'Chimney', kind: DeviceKind.appliance, icon: Icons.air),
    ],
  ),
  Space(
    id: 'master_bedroom',
    thumbnail: 'images/spaces/master_bedroom_img.png',
    label: 'Master bedroom',
    image: 'images/master_bedroom.png',
    devices: [
      SpaceDevice(
        name: 'NX Pro',
        kind: DeviceKind.lock,
        place: 'Wardrobe',
        image: 'images/devices/home/nx_pro.png',
        imageWidthFactor: 0.46,
        imageHeightFactor: 0.5,
        userCount: 6,
        trailDeviceId: 'nx_pro',
        lockerStyle: true,
        backdrop: 'images/backdrops/wardrobe_safe.jpg',
        infoCards: [
          DeviceInfoCard(title: 'Generate OTP', glyph: 'otp'),
          DeviceInfoCard(
            title: 'Battery : 76%',
            battery: 0.76,
            details: [
              DeviceStat(
                label: 'Level',
                icon: Icons.battery_5_bar_rounded,
                value: '76%',
                dot: _green,
              ),
              DeviceStat(
                label: 'Status',
                icon: Icons.check_circle_outline_rounded,
                value: 'Good',
                dot: _green,
              ),
            ],
          ),
        ],
      ),
      SpaceDevice(
        name: 'Wardrobe Lock',
        cardTitle: 'Astron',
        place: 'Wardrobe',
        kind: DeviceKind.lock,
        image: 'images/devices/home/astron.png',
        imageHeightFactor: 0.6,
        trailDeviceId: 'astron',
        userCount: 6,
        backdrop: 'images/backdrops/astron.jpg',
        infoCards: [
          DeviceInfoCard(
            title: 'Device Vitals',
            glyph: 'device_vitals',
            details: [
              DeviceStat(
                label: 'Status',
                icon: Icons.wifi,
                value: 'Online',
                dot: _green,
              ),
              DeviceStat(
                label: 'Door',
                icon: Icons.door_front_door_outlined,
                value: 'Closed',
                dot: _green,
              ),
              DeviceStat(
                label: 'Battery',
                icon: Icons.battery_charging_full_outlined,
                value: 'Good',
                dot: _green,
              ),
            ],
          ),
          DeviceInfoCard(title: 'Passage Mode', glyph: 'passage_mode'),
        ],
      ),
      SpaceDevice(
        name: 'Air Conditioner',
        kind: DeviceKind.appliance,
        icon: Icons.ac_unit,
      ),
      SpaceDevice(
        name: 'Bedside Lamp',
        kind: DeviceKind.light,
        icon: Icons.lightbulb_outline,
      ),
      SpaceDevice(
        name: 'Smart Curtains',
        kind: DeviceKind.appliance,
        icon: Icons.curtains_outlined,
      ),
    ],
  ),
  Space(
    id: 'balcony',
    thumbnail: 'images/spaces/balcony_img.png',
    label: 'Balcony',
    image: 'images/balcony.png',
    devices: [
      SpaceDevice(
        name: 'Outdoor Camera',
        kind: DeviceKind.camera,
        icon: Icons.videocam_outlined,
        userCount: 6,
        feed: 'images/cameras/front_garden.jpg',
      ),
      SpaceDevice(
        name: 'Garden Lights',
        kind: DeviceKind.light,
        icon: Icons.light_outlined,
      ),
    ],
  ),
  Space(
    id: 'back_door',
    partOf: 'entrance',
    label: 'Back door',
    image: 'images/entrance.png',
    devices: [
      SpaceDevice(
        name: 'GSL D1',
        kind: DeviceKind.lock,
        place: 'Back door',
        image: 'images/devices/home/gsl_d1.png',
        trailDeviceId: 'gsl_d1',
        userCount: 6,
        backdrop: 'images/backdrops/front_door.jpg',
        infoCards: [
          DeviceInfoCard(
            title: 'Battery : 10%',
            battery: 0.1,
            details: [
              DeviceStat(
                label: 'Level',
                icon: Icons.battery_1_bar_rounded,
                value: '10%',
                dot: _red,
              ),
              DeviceStat(
                label: 'Status',
                icon: Icons.warning_amber_rounded,
                value: 'Low',
                dot: _red,
              ),
              DeviceStat(
                label: 'Batteries',
                icon: Icons.battery_std_rounded,
                value: '4 \u00d7 AA alkaline',
              ),
              DeviceStat(
                label: 'Last changed',
                icon: Icons.history,
                value: '8 months ago',
              ),
            ],
            note:
                'The battery is low. Change the batteries soon, or use the '
                'emergency USB-C port if it runs out.',
          ),
          DeviceInfoCard(
            title: 'Bluetooth',
            icon: Icons.bluetooth_connected_rounded,
            details: [
              DeviceStat(
                label: 'Status',
                icon: Icons.bluetooth_connected_rounded,
                value: 'Connected',
                dot: _green,
              ),
              DeviceStat(
                label: 'Signal',
                icon: Icons.network_cell_rounded,
                value: 'Strong',
                dot: _green,
              ),
              DeviceStat(
                label: 'Range',
                icon: Icons.social_distance_rounded,
                value: 'About 10 m',
              ),
              DeviceStat(
                label: 'Paired with',
                icon: Icons.smartphone_rounded,
                value: 'This phone',
              ),
            ],
            note: 'Unlock from up to about 10 m away, with Bluetooth on.',
          ),
        ],
      ),
      SpaceDevice(
        name: 'Eve Pro 4G Mini-PT',
        kind: DeviceKind.camera,
        place: 'Back door',
        image: 'images/devices/home/eve_pro_4g_mini_pt.png',
        imageHeightFactor: 0.6,
        trailDeviceId: 'eve_mini_pt',
        userCount: 6,
        feed: 'images/cameras/street.jpg',
      ),
    ],
  ),
  Space(
    id: 'kids_bedroom',
    partOf: 'master_bedroom',
    label: 'Kids bedroom',
    image: 'images/master_bedroom.png',
    devices: [
      SpaceDevice(
        name: 'Rion',
        place: 'Wardrobe',
        kind: DeviceKind.lock,
        image: 'images/devices/home/rion.png',
        imageHeightFactor: 0.6,
        trailDeviceId: 'rion',
        userCount: 2,
      ),
    ],
  ),
];
