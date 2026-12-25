import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/device_actions.dart';
import 'package:godrej_one_sdk/widgets/doorbell_picture.dart';
import 'package:godrej_one_sdk/widgets/glassy_container.dart';
import 'package:godrej_one_sdk/widgets/locker_hold_to_unlock.dart';
import 'package:godrej_one_sdk/widgets/round_hold_to_unlock.dart';

const _brand = Color(0xFF810055);
const _onBorder = Color(0xFF8DFC63);
const _green = Color(0xFF22C55E);
const _gap = 10.0;

const _labelStyle = TextStyle(
  fontSize: 15,
  color: _brand,
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
);

/// The controls on a device's page, assembled from the device itself.
///
/// A lock gets a round hold-to-unlock button in the middle of the page
/// (a locker, opened with an OTP, does without) over tiles two to a row: its
/// own [SpaceDevice.infoCards] — "Device Vitals", "Gateway"… — then "Manage
/// User" and "Activity Trail". A video door phone has who's at the door at
/// the top of the page, over tiles of its own. Every other device gets:
///
/// * a status card of its [SpaceDevice.stats];
/// * a shortcut that fits its [DeviceKind];
/// * its on/off switch, plus brightness for lights.
///
/// So a new device needs only data, not a new screen. Cameras have a page of
/// their own, the `CameraLayout`.
class DeviceControlPanel extends StatelessWidget {
  const DeviceControlPanel({
    super.key,
    required this.device,
    required this.name,
    required this.deviceKey,
  });

  final SpaceDevice device;

  /// What the resident calls it.
  final String name;

  /// Its [Space.deviceKeyOf].
  final String deviceKey;

  @override
  Widget build(BuildContext context) {
    return switch (device.kind) {
      DeviceKind.lock => _lockLayout(context),
      DeviceKind.doorbell => _doorbellLayout(context),
      _ => _switchLayout(context),
    };
  }

  Widget _lockLayout(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Column(
      children: [
        Expanded(
          child: device.lockerStyle
              ? const SizedBox()
              : Align(
                  // As far above the tiles as in the design.
                  alignment: const Alignment(0, 0.77),
                  // Shrinks where a small phone has no room for it.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DeviceLockButton(
                      device: device,
                      deviceKey: deviceKey,
                      size: (w * 0.33).clamp(112.0, 150.0),
                    ),
                  ),
                ),
        ),
        DeviceActionGrid(
          actions: [
            for (final card in device.infoCards)
              DeviceAction(
                title: card.title,
                glyph: _glyphOf(card),
                onTap: () => card.details.isEmpty
                    ? showElegantToast(context, '${card.title} coming soon')
                    : _showInfoSheet(context, card),
              ),
            ...accessActions(context, device),
          ],
        ),
      ],
    );
  }

  Widget _doorbellLayout(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Align(
              alignment: Alignment.topCenter,
              child: DoorbellPicture(
                image: device.feed!,
                label: 'Picture from $name',
              ),
            ),
          ),
        ),
        DeviceActionGrid(
          actions: [
            DeviceAction(
              title: '2 way talk',
              glyph: const DeviceGlyph('two_way_talk', height: 28),
              onTap: () => showElegantToast(context, '2 way talk coming soon'),
            ),
            DeviceAction(
              title: 'Capture when ringing',
              glyph: const DeviceGlyph('capture_when', height: 25),
              onTap: () =>
                  showElegantToast(context, 'Capture when ringing coming soon'),
            ),
            ...accessActions(context, device),
          ],
        ),
      ],
    );
  }

  static Widget _glyphOf(DeviceInfoCard card) => switch (card) {
    DeviceInfoCard(:final glyph?) => DeviceGlyph(glyph),
    DeviceInfoCard(:final battery?) => BatteryGlyph(level: battery),
    _ => Icon(card.icon, color: _brand, size: 26),
  };

  Widget _switchLayout(BuildContext context) {
    final (title, icon, soon) = device.kind == DeviceKind.sensor
        ? ('Alerts', Icons.notifications_active, 'Alerts')
        : ('Schedule', Icons.schedule, 'Schedules');
    final shortcut = DeviceAction(
      title: title,
      glyph: Icon(icon, color: _brand, size: 24),
      onTap: () => showElegantToast(context, '$soon coming soon'),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: _gap,
      children: [
        _StatsCard(stats: device.stats),
        GlassyContainer(
          height: 84,
          width: double.infinity,
          padding: EdgeInsets.zero,
          onTap: shortcut.onTap,
          child: DeviceActionFace(shortcut),
        ),
        DevicePowerPill(device: device, deviceKey: deviceKey),
        if (device.kind == DeviceKind.light)
          DeviceBrightnessCard(deviceKey: deviceKey),
      ],
    );
  }

  void _showInfoSheet(BuildContext context, DeviceInfoCard card) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InfoSheet(deviceName: name, card: card),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final List<DeviceStat> stats;

  @override
  Widget build(BuildContext context) {
    return GlassyContainer(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          for (final stat in stats)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(stat.label, style: _labelStyle),
                  const SizedBox(height: 12),
                  Icon(stat.icon, color: _brand, size: 22),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (stat.dot != null) ...[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: stat.dot,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 9),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          stat.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _labelStyle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A lock's hold-to-unlock button: a door lock's, which locks itself again,
/// or a locker's, which stays open until it's tapped.
class DeviceLockButton extends StatelessWidget {
  const DeviceLockButton({
    super.key,
    required this.device,
    required this.deviceKey,
    required this.size,
  });

  final SpaceDevice device;
  final String deviceKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    if (device.lockerStyle) {
      return LockerHoldToUnlock(
        size: size,
        unlocked: states.isUnlocked(deviceKey),
        onUnlocked: () => states.unlock(deviceKey, after: null),
        onLocked: () => states.lock(deviceKey),
      );
    }
    return RoundHoldToUnlock(
      target: _target,
      size: size,
      secondsLeft: states.secondsLeft(deviceKey),
      onUnlocked: () => states.unlock(deviceKey),
    );
  }

  /// "main door", for a lock on a door the resident has a name for.
  String? get _target {
    final place = device.place?.toLowerCase();
    return place != null && place.endsWith('door') ? place : null;
  }
}

/// The big switch of a light or an appliance, or the one that arms a
/// sensor.
class DevicePowerPill extends StatelessWidget {
  const DevicePowerPill({
    super.key,
    required this.device,
    required this.deviceKey,
  });

  final SpaceDevice device;
  final String deviceKey;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    final on = states.isOn(deviceKey);
    void toggle() => states.setOn(deviceKey, !on);
    return device.kind == DeviceKind.sensor
        ? _TogglePill(
            on: on,
            onTap: toggle,
            icon: Icons.shield_outlined,
            onIcon: Icons.shield,
            title: '${device.name} · ${on ? 'Armed' : 'Disarmed'}',
            subtitle: on ? 'You’ll be alerted on any trigger' : 'Tap to arm',
          )
        : _TogglePill(
            on: on,
            onTap: toggle,
            icon: Icons.power_settings_new,
            title: '${device.name} · ${on ? 'On' : 'Off'}',
            subtitle: on ? 'Tap to switch off' : 'Tap to switch on',
          );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.on,
    required this.onTap,
    required this.icon,
    this.onIcon,
    required this.title,
    required this.subtitle,
  });

  final bool on;
  final VoidCallback onTap;
  final IconData icon;
  final IconData? onIcon;
  final String title, subtitle;

  @override
  Widget build(BuildContext context) {
    const height = 76.0;
    const knob = height - 16;

    return GlassyContainer(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      borderExists: on,
      borderColor: _onBorder,
      onTap: onTap,
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: knob,
            height: knob,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? _brand : Colors.white.withValues(alpha: 0.85),
            ),
            child: Icon(
              on ? (onIcon ?? icon) : icon,
              color: on ? Colors.white : _brand,
              size: knob * 0.4,
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'GEG',
                    package: 'godrej_one_sdk',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _brand,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'GEG',
                    package: 'godrej_one_sdk',
                    fontSize: 10,
                    color: _brand,
                  ),
                ),
              ],
            ),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: on ? 1 : 0,
            child: const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.check_circle, color: _green, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

/// A light's brightness slider.
class DeviceBrightnessCard extends StatelessWidget {
  const DeviceBrightnessCard({super.key, required this.deviceKey});

  final String deviceKey;

  @override
  Widget build(BuildContext context) {
    final states = context.watch<DeviceStates>();
    final value = states.brightness(deviceKey);
    return GlassyContainer(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.brightness_6_outlined, color: _brand, size: 20),
              const SizedBox(width: 10),
              const Expanded(child: Text('Brightness', style: _labelStyle)),
              Text('${(value * 100).round()}%', style: _labelStyle),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _brand,
              inactiveTrackColor: _brand.withValues(alpha: 0.15),
              thumbColor: _brand,
              overlayColor: _brand.withValues(alpha: 0.12),
              trackHeight: 4,
            ),
            child: Slider(
              value: value,
              onChanged: (v) => states.setBrightness(deviceKey, v),
            ),
          ),
        ],
      ),
    );
  }
}

/// An info card's readings, in a sheet over the device page.
class _InfoSheet extends StatelessWidget {
  const _InfoSheet({required this.deviceName, required this.card});

  final String deviceName;
  final DeviceInfoCard card;

  @override
  Widget build(BuildContext context) {
    final image = card.image;
    final title = card.title.split(':').first.trim();
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6D6D6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: _labelStyle.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              deviceName,
              style: _labelStyle.copyWith(
                fontSize: 13,
                color: const Color(0xFF8A8A8A),
              ),
            ),
            if (image != null) ...[
              const SizedBox(height: 14),
              Center(
                child: Image.asset(
                  image,
                  package: 'godrej_one_sdk',
                  height: 130,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ],
            const SizedBox(height: 12),
            for (final (i, stat) in card.details.indexed) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFE4E4E4)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(stat.icon, color: _brand, size: 20),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        stat.label,
                        style: _labelStyle.copyWith(
                          color: const Color(0xFF6B6B6B),
                        ),
                      ),
                    ),
                    if (stat.dot != null) ...[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: stat.dot,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 9),
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(stat.value, style: _labelStyle),
                  ],
                ),
              ),
            ],
            if (card.note != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _brand.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  card.note!,
                  style: _labelStyle.copyWith(fontSize: 13, height: 1.45),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
