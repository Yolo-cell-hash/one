import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/home3d/godrej_house.dart';
import 'package:godrej_one_sdk/home3d/house_contents.dart';
import 'package:godrej_one_sdk/models/home_device.dart';
import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/widgets/action_card.dart';
import 'package:godrej_one_sdk/widgets/device_control_panel.dart';
import 'package:godrej_one_sdk/widgets/space_toggle.dart';

const _brand = Color(0xFF810055);
const _grey = Color(0xFF7A7280);
const _amber = Color(0xFFE99A07);
const _red = Color(0xFFEF4444);

const _text = TextStyle(
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
  color: _brand,
);

const _shadow = [
  BoxShadow(
    color: Color(0x1F3A1430),
    blurRadius: 24,
    spreadRadius: -4,
    offset: Offset(0, 10),
  ),
  BoxShadow(color: Color(0x143A1430), blurRadius: 6, offset: Offset(0, 1)),
];

/// The white card over the house that a room or a device opens.
class HousePanel extends StatelessWidget {
  const HousePanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: _shadow,
      ),
      // Keeps a tap on the card from reaching the house behind it.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () {},
        child: child,
      ),
    );
  }
}

/// A panel's top row: a title over a line of detail, what controls it, and
/// a close button.
class _PanelHeader extends StatelessWidget {
  const _PanelHeader({
    this.leading,
    required this.title,
    required this.detail,
    this.trailing,
    required this.closeLabel,
    required this.onClose,
  });

  final Widget? leading;
  final String title, detail;
  final Widget? trailing;
  final String closeLabel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (leading case final leading?) ...[
          leading,
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text.copyWith(
                  fontSize: 18,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text.copyWith(fontSize: 12.5, color: _grey),
              ),
            ],
          ),
        ),
        ?trailing,
        IconButton(
          tooltip: closeLabel,
          onPressed: onClose,
          icon: const Icon(Icons.close_rounded, color: _grey, size: 22),
        ),
      ],
    );
  }
}

/// [SpaceToggle] with room for a finger, and its name for screen readers.
class _Switch extends StatelessWidget {
  const _Switch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      toggled: value,
      label: label,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
          child: SpaceToggle(value: value, onChanged: onChanged),
        ),
      ),
    );
  }
}

/// A room of the 3D home: its master switch, its devices, and the way to
/// its own page.
class HouseRoomPanel extends StatelessWidget {
  const HouseRoomPanel({
    super.key,
    required this.space,
    required this.devices,
    required this.onDevice,
    required this.onOpen,
    required this.onClose,
  });

  final Space space;
  final List<PlacedDevice> devices;
  final ValueChanged<PlacedDevice> onDevice;
  final VoidCallback onOpen, onClose;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    final count = devices.length;
    final on = space.switchedKeys.where(states.isOn).length;
    return HousePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 6, 6),
            child: _PanelHeader(
              title: space.label,
              detail:
                  '$count ${count == 1 ? 'device' : 'devices'}'
                  '${space.switchedKeys.isEmpty ? '' : ' · $on on'}',
              trailing: space.switchedKeys.isEmpty
                  ? null
                  : _Switch(
                      label: 'Everything in ${space.label}',
                      value: states.isRoomOn(space),
                      onChanged: (on) => states.setRoomOn(space, on),
                    ),
              closeLabel: 'Back to the whole house',
              onClose: onClose,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final device in devices)
                  _DeviceTile(device: device, onTap: () => onDevice(device)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: BrandPillButton(
                label: 'Open space',
                centered: true,
                fontSize: 14.5,
                padding: const EdgeInsets.symmetric(vertical: 11),
                onTap: onOpen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device, required this.onTap});

  final PlacedDevice device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    final status = device.statusIn(states);
    return Semantics(
      container: true,
      button: true,
      label: '${device.name}, $status',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 84,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              children: [
                DeviceDot(device: device),
                const SizedBox(height: 6),
                Text(
                  device.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: _text.copyWith(fontSize: 11.5, height: 1.15),
                ),
                Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text.copyWith(fontSize: 10.5, color: _grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A device's glyph in a disc, coloured like its pin.
class DeviceDot extends StatelessWidget {
  const DeviceDot({super.key, required this.device, this.size = 42});

  final PlacedDevice device;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = device.inHouse(context.watch<DeviceStates>());
    final colors = godrejHomeTheme.pin(look.tone);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.fill,
        border: Border.all(color: colors.rim, width: 1.4),
      ),
      child: Icon(look.icon, size: size * 0.5, color: colors.glyph),
    );
  }
}

/// A device of the 3D home, with its one main control: a switch and
/// brightness, hold-to-unlock, or a camera's picture. Its page has the
/// rest.
class HouseDeviceCard extends StatelessWidget {
  const HouseDeviceCard({
    super.key,
    required this.device,
    required this.onOpen,
    required this.onClose,
  });

  final PlacedDevice device;
  final VoidCallback onOpen, onClose;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    final id = device.id;
    final status = device.statusIn(states);
    return HousePanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 6, 4),
            child: _PanelHeader(
              leading: DeviceDot(device: device),
              title: device.name,
              detail: '${device.location} · $status',
              trailing: device.hasSwitch
                  ? _Switch(
                      label: device.name,
                      value: states.isOn(id),
                      onChanged: (on) => states.setOn(id, on),
                    )
                  : null,
              closeLabel: 'Back to the room',
              onClose: onClose,
            ),
          ),
          if (device.alert case final alert?) _AlertLine(device.health, alert),
          if (device.isLight) _Brightness(id: id),
          if (device.isLock) _LockStage(device: device),
          if (device.device.feed case final feed?)
            _CameraPicture(feed: feed, onTap: onOpen),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: BrandPillButton(
                label: 'Open device',
                centered: true,
                fontSize: 14.5,
                padding: const EdgeInsets.symmetric(vertical: 11),
                onTap: onOpen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertLine extends StatelessWidget {
  const _AlertLine(this.health, this.text);

  final DeviceHealth health;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = health == DeviceHealth.offline ? _red : _amber;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _text.copyWith(fontSize: 12, height: 1.25),
            ),
          ),
        ],
      ),
    );
  }
}

class _Brightness extends StatelessWidget {
  const _Brightness({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    final on = states.isOn(id);
    final value = states.brightness(id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(Icons.brightness_6_outlined, color: _brand, size: 20),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: _brand.withValues(alpha: on ? 1 : 0.35),
                inactiveTrackColor: _brand.withValues(alpha: 0.15),
                thumbColor: _brand,
                overlayColor: _brand.withValues(alpha: 0.12),
                trackHeight: 4,
              ),
              child: Slider(
                value: value,
                semanticFormatterCallback: (v) =>
                    'Brightness ${(v * 100).round()}%',
                // Brightening a light that's off switches it on.
                onChanged: (v) => states
                  ..setBrightness(id, v)
                  ..setOn(id, true),
              ),
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '${(value * 100).round()}%',
              textAlign: TextAlign.end,
              style: _text.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// The hold-to-unlock button, which is drawn for a photo behind it, on the
/// brand's colour.
class _LockStage extends StatelessWidget {
  const _LockStage({required this.device});

  final PlacedDevice device;

  @override
  Widget build(BuildContext context) {
    // On a short screen it leaves room to see the door open.
    final compact = MediaQuery.sizeOf(context).height < 740;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: compact
          ? const EdgeInsets.fromLTRB(12, 12, 12, 8)
          : const EdgeInsets.fromLTRB(12, 22, 12, 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8E1564), Color(0xFF5E003E)],
        ),
      ),
      child: DeviceLockButton(
        device: device.device,
        deviceKey: device.id,
        size: compact ? 68 : 92,
      ),
    );
  }
}

class _CameraPicture extends StatelessWidget {
  const _CameraPicture({required this.feed, required this.onTap});

  final String feed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Semantics(
        button: true,
        label: 'Live picture. Opens the device',
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 118,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    feed,
                    package: 'godrej_one_sdk',
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        spacing: 5,
                        children: [
                          const CircleAvatar(
                            radius: 3.5,
                            backgroundColor: _red,
                          ),
                          Text(
                            'Live',
                            style: _text.copyWith(
                              fontSize: 11.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A status at the top of the 3D home — "5 lights on". Tapping it points
/// out the devices it's about.
class HouseChip extends StatelessWidget {
  const HouseChip({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.iconColor = _brand,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final ink = selected ? Colors.white : _brand;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(11, 9, 14, 9),
          decoration: BoxDecoration(
            color: selected ? _brand : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: _shadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: selected ? Colors.white : iconColor),
              const SizedBox(width: 6),
              Text(label, style: _text.copyWith(fontSize: 12.5, color: ink)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round button over the house.
class HouseButton extends StatelessWidget {
  const HouseButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
  });

  /// Its tooltip, and its name for screen readers.
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: _shadow,
          ),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(
                dimension: 44,
                child: Center(child: ExcludeSemantics(child: child)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
