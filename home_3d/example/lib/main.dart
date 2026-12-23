import 'package:flutter/material.dart';
import 'package:home_3d/home_3d.dart';

import 'house.dart';

void main() => runApp(const ExampleApp());

const _accent = Color(0xFF3F51B5);

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'home_3d',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _accent),
    home: const HomePage(),
  );
}

/// A device as your app might know it.
class Device {
  Device(this.id, this.room, this.name, this.icon, {this.isLock = false});

  final String id, room, name;
  final IconData icon;
  final bool isLock;

  /// Switched on or, for a lock, open.
  bool isOn = false;

  String get status =>
      isLock ? (isOn ? 'Open' : 'Locked') : (isOn ? 'On' : 'Off');

  /// The same device for the 3D home.
  HouseDevice get inHouse => HouseDevice(
    id: id,
    room: room,
    label: '$name, $status',
    icon: isLock && isOn ? Icons.lock_open : icon,
    tone: isLock
        ? (isOn ? PinTone.open : PinTone.active)
        : (isOn ? PinTone.active : PinTone.idle),
    look: isLock
        ? DeviceLook(open: isOn ? 1 : 0)
        : DeviceLook(on: isOn ? 1 : 0, level: isOn ? 1 : 0),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _devices = [
    Device('tv', 'living', 'TV', Icons.tv),
    Device('lamp', 'living', 'Ceiling light', Icons.light)..isOn = true,
    Device('vacuum', 'bedroom', 'Vacuum', Icons.cleaning_services),
    Device('front_door', 'hall', 'Front door', Icons.lock, isLock: true),
  ];

  String? _room, _device;
  bool _flat = false;
  int _resets = 0;

  void _pick({String? room, String? device}) => setState(() {
    _room = room;
    _device = device;
  });

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final d in _devices)
        if (_device == null ? d.room == _room : d.id == _device) d,
    ];
    final title = _room == null ? null : house.room(_room!)!.name;
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: const Text('My home'),
        actions: [
          IconButton(
            tooltip: _flat ? 'Show in 3D' : 'Show as a flat plan',
            icon: Icon(_flat ? Icons.view_in_ar : Icons.map_outlined),
            onPressed: () => setState(() => _flat = !_flat),
          ),
          IconButton(
            tooltip: 'Reset the view',
            icon: const Icon(Icons.restart_alt),
            onPressed: () {
              _pick();
              _resets++;
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Home3DView(
              house: house,
              devices: [for (final d in _devices) d.inHouse],
              theme: const Home3DTheme(accent: _accent),
              room: _room,
              device: _device,
              flat: _flat,
              resets: _resets,
              // The panel covers the bottom of the view.
              padding: EdgeInsets.only(bottom: title == null ? 0 : 230),
              onRoom: (room) => _pick(room: room.id),
              onDevice: (d) => _pick(room: d.room, device: d.id),
              onOutside: _pick,
            ),
          ),
          if (title != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Card(
                margin: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      title: Text(title),
                      trailing: IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close),
                        onPressed: _pick,
                      ),
                    ),
                    for (final d in shown)
                      SwitchListTile(
                        secondary: Icon(d.icon),
                        title: Text(d.name),
                        subtitle: Text(d.status),
                        value: d.isOn,
                        onChanged: (on) => setState(() => d.isOn = on),
                      ),
                    if (shown.isEmpty)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: Text('No devices here'),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
