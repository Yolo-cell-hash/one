import 'package:flutter/material.dart';

/// The filter chips over the device lists. "All" isn't a category — it's
/// represented by a `null` selection instead.
enum DeviceCategory {
  locks('Locks'),
  safes('Safes and Lockers'),
  cameras('Cameras'),
  appliance('Appliance'),
  sensors('Sensors');

  const DeviceCategory(this.label);

  final String label;
}

/// One line in a device's activity trail: who did what, and when.
class TrailEvent {
  const TrailEvent(this.actor, this.action, this.time, {this.daysAgo = 0});

  final String actor;
  final String action;
  final TimeOfDay time;

  /// The placeholder events stay recent by being dated back from today.
  final int daysAgo;

  DateTime at(DateTime now) =>
      DateTime(now.year, now.month, now.day - daysAgo, time.hour, time.minute);

  /// "05:30 AM" — zero-padded 12-hour clock, which `TimeOfDay.format`
  /// doesn't give us (it drops the leading zero).
  String get formattedTime {
    final hour = switch (time.hourOfPeriod) {
      0 => '12',
      final h => '$h'.padLeft(2, '0'),
    };
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}

/// A device on the account, as the Devices list and the Activity Trail show
/// it.
class TrailDevice {
  const TrailDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    required this.category,
    this.image,
    this.icon,
    this.events = const [],
  }) : assert(image != null || icon != null);

  /// The same id as its card on Home (see `HomeDevice`).
  final String id;
  final String name;

  /// Shown under the name — "Digital Lock", "VDP".
  final String type;

  /// Where it's installed — "Main door". Prefixes every event line.
  final String location;
  final DeviceCategory category;

  /// Product shot, or a glyph for a device without one.
  final String? image;
  final IconData? icon;
  final List<TrailEvent> events;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) || type.toLowerCase().contains(q);
  }

  TrailDevice renamed(String? name) => name == null
      ? this
      : TrailDevice(
          id: id,
          name: name,
          type: type,
          location: location,
          category: category,
          image: image,
          icon: icon,
          events: events,
        );
}

/// An event with the device it happened on.
typedef TrailEntry = ({TrailDevice device, TrailEvent event, DateTime at});

/// Everything that has happened on [devices] up to [now], newest first.
List<TrailEntry> trailOf(Iterable<TrailDevice> devices, DateTime now) => [
  for (final device in devices)
    for (final event in device.events)
      if (!event.at(now).isAfter(now))
        (device: device, event: event, at: event.at(now)),
]..sort((a, b) => b.at.compareTo(a.at));

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "22nd December 2026".
String trailDate(DateTime date) {
  final day = date.day;
  final suffix = switch (day) {
    11 || 12 || 13 => 'th',
    _ => switch (day % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    },
  };
  return '$day$suffix ${_months[date.month - 1]} ${date.year}';
}

/// Placeholder data until the device / audit-log APIs are wired up.
const List<TrailDevice> demoTrailDevices = [
  TrailDevice(
    id: 'gsl_d1',
    name: 'Advantis GSL D1',
    type: 'Digital Lock',
    location: 'Back door',
    category: DeviceCategory.locks,
    image: 'images/devices/advantis_gsl_d1.png',
    events: [
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 5, minute: 30),
      ),
      TrailEvent('Ron', 'Opened using keypad', TimeOfDay(hour: 7, minute: 15)),
      TrailEvent(
        'Riya',
        'Locked using bluetooth',
        TimeOfDay(hour: 18, minute: 40),
        daysAgo: 1,
      ),
      TrailEvent(
        'Ishwarya',
        'Opened using fingerprint',
        TimeOfDay(hour: 11, minute: 2),
        daysAgo: 2,
      ),
    ],
  ),
  TrailDevice(
    id: 'astron',
    name: 'Astron',
    type: 'Furniture Lock',
    location: 'Master bedroom',
    category: DeviceCategory.locks,
    image: 'images/devices/astron.png',
    events: [
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 8, minute: 20),
        daysAgo: 1,
      ),
      TrailEvent(
        'Ashwanth',
        'Opened using fingerprint',
        TimeOfDay(hour: 21, minute: 10),
        daysAgo: 3,
      ),
    ],
  ),
  TrailDevice(
    id: 'rion',
    name: 'Rion',
    type: 'Furniture Lock',
    location: 'Kids bedroom',
    category: DeviceCategory.locks,
    image: 'images/devices/rion.png',
    events: [
      TrailEvent(
        'Ishwarya',
        'Opened using fingerprint',
        TimeOfDay(hour: 6, minute: 45),
      ),
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 20, minute: 5),
        daysAgo: 2,
      ),
    ],
  ),
  TrailDevice(
    id: 'iot9',
    name: 'Advantis IoT9',
    type: 'Digital Lock',
    location: 'Main door',
    category: DeviceCategory.locks,
    image: 'images/devices/advantis_iot9.png',
    events: [
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 5, minute: 50),
      ),
      TrailEvent('Ron', 'Opened using keypad', TimeOfDay(hour: 8, minute: 0)),
      TrailEvent(
        'Ashwanth',
        'Opened using bluetooth',
        TimeOfDay(hour: 9, minute: 43),
      ),
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 12, minute: 30),
      ),
      TrailEvent(
        'Ishwarya',
        'Opened using fingerprint',
        TimeOfDay(hour: 14, minute: 30),
        daysAgo: 1,
      ),
      TrailEvent(
        'Ashwanth',
        'Opened using fingerprint',
        TimeOfDay(hour: 16, minute: 56),
        daysAgo: 1,
      ),
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 9, minute: 56),
        daysAgo: 4,
      ),
    ],
  ),
  TrailDevice(
    id: 'nx_pro',
    name: 'NX Pro',
    type: 'Home Locker',
    location: 'Master bedroom',
    category: DeviceCategory.safes,
    image: 'images/devices/nx_pro.png',
    events: [
      TrailEvent(
        'Riya',
        'Opened using fingerprint',
        TimeOfDay(hour: 7, minute: 5),
      ),
      TrailEvent(
        'Riya',
        'Locked from the app',
        TimeOfDay(hour: 19, minute: 25),
        daysAgo: 3,
      ),
    ],
  ),
  TrailDevice(
    id: 'vdb',
    name: 'Video Door Phone',
    type: 'VDP',
    location: 'Main door',
    category: DeviceCategory.cameras,
    image: 'images/devices/video_door_bell.png',
    events: [
      TrailEvent(
        'Visitor',
        'Rang the doorbell',
        TimeOfDay(hour: 10, minute: 12),
        daysAgo: 1,
      ),
      TrailEvent(
        'Riya',
        'Answered on video call',
        TimeOfDay(hour: 10, minute: 13),
        daysAgo: 1,
      ),
      TrailEvent(
        'Ashwanth',
        'Viewed live feed',
        TimeOfDay(hour: 19, minute: 5),
        daysAgo: 5,
      ),
    ],
  ),
  TrailDevice(
    id: 'eve_bullet',
    name: 'Eve Pro 4G Bullet',
    type: 'Security Camera',
    location: 'Main door',
    category: DeviceCategory.cameras,
    image: 'images/devices/eve_pro_4g_bullet.png',
    events: [
      TrailEvent('Camera', 'Motion detected', TimeOfDay(hour: 4, minute: 18)),
      TrailEvent(
        'Riya',
        'Viewed live feed',
        TimeOfDay(hour: 22, minute: 15),
        daysAgo: 1,
      ),
    ],
  ),
  TrailDevice(
    id: 'eve_mini_pt',
    name: 'Eve Pro 4G Mini-PT',
    type: 'Security Camera',
    location: 'Back door',
    category: DeviceCategory.cameras,
    image: 'images/devices/eve_pro_4g_mini_pt.png',
    events: [
      TrailEvent(
        'Camera',
        'Motion detected',
        TimeOfDay(hour: 23, minute: 40),
        daysAgo: 2,
      ),
    ],
  ),
];
