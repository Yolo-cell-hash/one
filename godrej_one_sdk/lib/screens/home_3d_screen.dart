import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:home_3d/home_3d.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/home3d/godrej_house.dart';
import 'package:godrej_one_sdk/home3d/house_contents.dart';
import 'package:godrej_one_sdk/models/home_device.dart';
import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/bar_metrics.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';
import 'package:godrej_one_sdk/widgets/home_3d_panels.dart';

const _brand = Color(0xFF810055);

/// What a status chip points out in the house.
enum _Topic { lights, locks, alerts }

/// The home in 3D, opened from Home's header: its rooms, and in them the
/// devices, doing what they're doing right now. Tapping a room flies in and
/// shows its devices; tapping a device shows its main control. From either
/// one the space's and the device's own pages open.
class Home3DScreen extends StatefulWidget {
  const Home3DScreen({super.key});

  static void open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const Home3DScreen()));

  @override
  State<Home3DScreen> createState() => _Home3DScreenState();
}

class _Home3DScreenState extends State<Home3DScreen> {
  /// What's picked: a room, or a room and a device in it.
  String? _room, _device;
  _Topic? _topic;
  bool _plan = false;
  int _resets = 0;

  /// "Tap a room…", until the house is first touched.
  bool _hint = true;
  double _panelHeight = 0;

  bool get _atHome => _room == null && _device == null && _topic == null;

  /// One step out: the device, its room, the whole house.
  void _back() => setState(() {
    if (_device != null) {
      _device = null;
    } else {
      _room = null;
      _topic = null;
    }
  });

  void _pickRoom(String id) => setState(() {
    _room = id;
    _device = null;
    _topic = null;
  });

  /// Shows [device]'s controls, or says why it has none.
  void _pickDevice(PlacedDevice device) {
    if (device.isOffline) {
      showElegantToast(context, '${device.name} is offline');
    } else if (device.device.comingSoon) {
      showElegantToast(context, '${device.name} coming soon');
    } else {
      setState(() {
        _room = device.room;
        _device = device.id;
        _topic = null;
      });
    }
  }

  void _pickTopic(_Topic topic) => setState(() {
    _topic = _topic == topic ? null : topic;
    _room = _device = null;
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    final gap = (w * 0.035).clamp(12.0, 18.0);
    final barTop = homeBarHeight(w) + media.padding.bottom + gap;

    final store = context.watch<ProfileStore>();
    final states = context.watch<DeviceStates>();
    final city = store.property.location.split(',').last.trim();
    final devices = placedDevices(store);
    final device = devices.where((d) => d.id == _device).firstOrNull;
    final space = listedSpaces.where((s) => s.id == _room).firstOrNull;

    final panel = device != null
        ? HouseDeviceCard(
            key: ValueKey(device.id),
            device: device,
            onOpen: () => SpaceDetailScreen.open(
              context,
              spaceId: device.space.id,
              deviceName: device.device.name,
            ),
            onClose: _back,
          )
        : space != null
        ? HouseRoomPanel(
            key: ValueKey(space.id),
            space: space,
            devices: [
              for (final device in devices)
                if (device.room == space.id) device,
            ],
            onDevice: _pickDevice,
            onOpen: () => SpaceDetailScreen.open(context, spaceId: space.id),
            onClose: _back,
          )
        : null;

    return PopScope(
      canPop: _atHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: BrandSheetPage(
        header: GreetingHeader(
          subtitle: '$city Home in 3D',
          actions: [
            HeaderButton(
              label: 'Back to your devices',
              onTap: () => Navigator.of(context).pop(),
              child: const Icon(
                Icons.grid_view_rounded,
                color: _brand,
                size: 19,
              ),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: (_) {
                  if (_hint) setState(() => _hint = false);
                },
                child: Home3DView(
                  house: godrejHouse,
                  theme: godrejHomeTheme,
                  devices: [for (final d in devices) d.inHouse(states)],
                  room: _room,
                  device: device?.id,
                  flat: _plan,
                  highlighted: switch (_topic) {
                    final topic? => {
                      for (final d in _about(topic, devices, states)) d.id,
                    },
                    null => null,
                  },
                  resets: _resets,
                  padding: EdgeInsets.only(
                    top: 58,
                    // The round buttons cover that side of a room.
                    right: panel == null ? 0 : 44,
                    bottom: barTop + (panel == null ? 0 : _panelHeight + 8),
                  ),
                  onRoom: (room) => _pickRoom(room.id),
                  onDevice: (picked) =>
                      _pickDevice(devices.firstWhere((d) => d.id == picked.id)),
                  onOutside: () {
                    if (!_atHome) _back();
                  },
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  spacing: 8,
                  children: [
                    for (final topic in _Topic.values)
                      ?_chip(topic, devices, states),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 66,
              right: 16,
              child: Column(
                spacing: 10,
                children: [
                  HouseButton(
                    label: _plan ? 'Show in 3D' : 'Show as a flat plan',
                    onTap: () => setState(() => _plan = !_plan),
                    child: Text(
                      _plan ? '3D' : '2D',
                      style: const TextStyle(
                        fontFamily: 'GEG',
                        package: 'godrej_one_sdk',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: _brand,
                      ),
                    ),
                  ),
                  HouseButton(
                    label: 'Reset the view',
                    onTap: () => setState(() {
                      _room = _device = null;
                      _topic = null;
                      _resets++;
                    }),
                    child: const Icon(
                      Icons.restart_alt_rounded,
                      color: _brand,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: barTop,
              child: AnimatedSwitcher(
                duration: Duration(
                  milliseconds: media.disableAnimations ? 0 : 280,
                ),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    // On its way out: it can't be tapped any more.
                    for (final old in previous)
                      IgnorePointer(key: old.key, child: old),
                    ?current,
                  ],
                ),
                child: panel == null
                    ? _Hint(key: const ValueKey('hint'), shown: _hint)
                    : KeyedSubtree(
                        key: panel.key,
                        child: _Measured(
                          onSize: (size) {
                            if (mounted && size.height != _panelHeight) {
                              setState(() => _panelHeight = size.height);
                            }
                          },
                          child: panel,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<PlacedDevice> _about(
    _Topic topic,
    List<PlacedDevice> devices,
    DeviceStates states,
  ) {
    List<PlacedDevice> some(bool Function(PlacedDevice) test) =>
        devices.where(test).toList();
    switch (topic) {
      case _Topic.lights:
        final on = some((d) => d.isLight && states.isOn(d.id));
        return on.isEmpty ? some((d) => d.isLight) : on;
      case _Topic.locks:
        final open = some((d) => d.isLock && states.isUnlocked(d.id));
        return open.isEmpty ? some((d) => d.isLock) : open;
      case _Topic.alerts:
        return some((d) => d.health != DeviceHealth.ok);
    }
  }

  /// The [topic]'s chip; `null` when there's nothing to say about it.
  Widget? _chip(_Topic topic, List<PlacedDevice> devices, DeviceStates states) {
    final about = _about(topic, devices, states);
    if (about.isEmpty) return null;
    final n = about.length;
    final (icon, label, color) = switch (topic) {
      _Topic.lights =>
        states.isOn(about.first.id)
            ? (
                Icons.lightbulb_rounded,
                n == 1 ? '1 light on' : '$n lights on',
                const Color(0xFFE99A07),
              )
            : (Icons.lightbulb_outline, 'Lights off', _brand),
      _Topic.locks =>
        states.isUnlocked(about.first.id)
            ? (Icons.lock_open_rounded, '$n unlocked', const Color(0xFF2FA82F))
            : (Icons.lock_rounded, 'All locked', _brand),
      _Topic.alerts => (
        Icons.error_rounded,
        n == 1 ? '1 alert' : '$n alerts',
        const Color(0xFFEF4444),
      ),
    };
    return HouseChip(
      icon: icon,
      label: label,
      iconColor: color,
      selected: _topic == topic,
      onTap: () => _pickTopic(topic),
    );
  }
}

/// How to get about, until the house is first touched.
class _Hint extends StatelessWidget {
  const _Hint({super.key, required this.shown});

  final bool shown;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: Center(
          child: Text(
            'Tap a room or a device · Drag to turn · Pinch to zoom',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
              fontSize: 12.5,
              color: _brand.withValues(alpha: 0.75),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reports its [child]'s size after each layout that changes it.
class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.onSize, required Widget super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasured(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasured renderObject) =>
      renderObject.onSize = onSize;
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this.onSize);

  ValueChanged<Size> onSize;
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _reported) return;
    final measured = _reported = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => onSize(measured));
  }
}
