import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/models/trail_device.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/screens/device_activity_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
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

/// The bottom half of a device's page, assembled from the device itself.
///
/// A lock gets a round hold-to-unlock button in the middle of the page, and
/// under it its shortcut tiles and [SpaceDevice.infoCards] ("Device
/// Vitals", "Gateway"…), two to a row. Every other device gets:
///
/// * a status card of its [SpaceDevice.stats];
/// * shortcut tiles — "Manage User" when it has users, "Activity Trail"
///   when it's linked to one, plus one that fits its [DeviceKind];
/// * the one primary control its kind calls for — hold-to-unlock for a
///   lock, a live view for cameras, an on/off switch (plus brightness for
///   lights) for everything else.
///
/// So a new device needs only data, not a new screen.
class DeviceControlPanel extends StatelessWidget {
  const DeviceControlPanel({
    super.key,
    required this.device,
    required this.deviceKey,
  });

  final SpaceDevice device;

  /// Its [Space.deviceKeyOf].
  final String deviceKey;

  @override
  Widget build(BuildContext context) {
    final shortcuts = _shortcuts(context);
    if (device.lockerStyle) return _lockerLayout(context);
    if (device.kind == DeviceKind.lock) return _lockLayout(context, shortcuts);

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: _gap,
      children: [
        _StatsCard(stats: device.stats),
        if (shortcuts.isNotEmpty)
          Row(
            spacing: _gap,
            children: [for (final s in shortcuts) Expanded(child: s)],
          ),
        ..._primaryControls(),
      ],
    );
  }

  /// The unlock button centred in the space above the tiles, which fill the
  /// bottom two to a row.
  Widget _lockLayout(BuildContext context, List<Widget> shortcuts) {
    final tiles = [
      ...shortcuts,
      for (final card in device.infoCards)
        _ShortcutTile(
          title: card.title,
          onTap: () => _showInfoSheet(context, card),
          child: _InfoGlyph(card: card),
        ),
    ];
    final w = MediaQuery.sizeOf(context).width;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: DeviceLockButton(
              device: device,
              deviceKey: deviceKey,
              size: (w * 0.36).clamp(124.0, 160.0),
            ),
          ),
        ),
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: _gap),
          Row(
            spacing: _gap,
            children: [
              Expanded(child: tiles[i]),
              Expanded(
                child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox(),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// A locker's page, as on the OTP Locker: the hold-to-unlock button that
  /// stays open until tapped, over four glass shortcuts.
  Widget _lockerLayout(BuildContext context) {
    const battery = 76;
    void soon(String what) => showElegantToast(context, '$what coming soon');
    final tiles = [
      _ShortcutTile(
        title: 'Generate OTP',
        onTap: () => soon('OTP generation'),
        child: const Icon(Icons.pin_rounded, color: _brand, size: 26),
      ),
      _ShortcutTile(
        title: 'Battery : $battery%',
        onTap: () =>
            showElegantToast(context, '${device.name} battery is at $battery%'),
        child: const _BatteryGlyph(level: battery / 100),
      ),
      _ShortcutTile(
        title: 'Manage User',
        onTap: () => soon('User management'),
        child: _AvatarStack(count: device.userCount),
      ),
      _ShortcutTile(
        title: 'Activity Trail',
        onTap: () => soon('${device.name} activity'),
        child: const Icon(Icons.access_time_filled, color: _brand, size: 24),
      ),
    ];
    final w = MediaQuery.sizeOf(context).width;
    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: const Alignment(0, 0.55),
            child: DeviceLockButton(
              device: device,
              deviceKey: deviceKey,
              size: (w * 0.31).clamp(116.0, 140.0),
            ),
          ),
        ),
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: _gap),
          Row(
            spacing: _gap,
            children: [
              Expanded(child: tiles[i]),
              Expanded(child: tiles[i + 1]),
            ],
          ),
        ],
      ],
    );
  }

  void _showInfoSheet(BuildContext context, DeviceInfoCard card) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InfoSheet(deviceName: device.name, card: card),
    );
  }

  List<Widget> _shortcuts(BuildContext context) {
    final trailId = device.trailDeviceId;
    final trailDevice = trailId == null
        ? null
        : demoTrailDevices.where((d) => d.id == trailId).firstOrNull;

    return [
      if (device.userCount > 0)
        _ShortcutTile(
          title: 'Manage User',
          onTap: () => showElegantToast(context, 'User management coming soon'),
          child: _AvatarStack(count: device.userCount),
        ),
      if (trailDevice != null)
        _ShortcutTile(
          title: 'Activity Trail',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DeviceActivityScreen(device: trailDevice),
            ),
          ),
          child: const Icon(Icons.access_time_filled, color: _brand, size: 24),
        ),
      if ((device.userCount == 0 || trailDevice == null) &&
          !(device.kind == DeviceKind.lock && device.infoCards.isNotEmpty))
        switch (device.kind) {
          DeviceKind.camera || DeviceKind.doorbell => _ShortcutTile(
            title: 'Recordings',
            onTap: () => showElegantToast(context, 'Recordings coming soon'),
            child: const Icon(Icons.video_library, color: _brand, size: 24),
          ),
          DeviceKind.sensor => _ShortcutTile(
            title: 'Alerts',
            onTap: () => showElegantToast(context, 'Alerts coming soon'),
            child: const Icon(
              Icons.notifications_active,
              color: _brand,
              size: 24,
            ),
          ),
          DeviceKind.light || DeviceKind.appliance => _ShortcutTile(
            title: 'Schedule',
            onTap: () => showElegantToast(context, 'Schedules coming soon'),
            child: const Icon(Icons.schedule, color: _brand, size: 24),
          ),
          DeviceKind.lock => _ShortcutTile(
            title: 'Settings',
            onTap: () => showElegantToast(context, 'Lock settings coming soon'),
            child: const Icon(Icons.settings, color: _brand, size: 24),
          ),
        },
    ];
  }

  List<Widget> _primaryControls() {
    switch (device.kind) {
      case DeviceKind.lock:
        return const []; // Laid out by _lockLayout.
      case DeviceKind.camera:
      case DeviceKind.doorbell:
        return [_LiveView(title: device.name)];
      case DeviceKind.light:
        return [
          DevicePowerPill(device: device, deviceKey: deviceKey),
          DeviceBrightnessCard(deviceKey: deviceKey),
        ];
      case DeviceKind.appliance:
        return [DevicePowerPill(device: device, deviceKey: deviceKey)];
      case DeviceKind.sensor:
        return [DevicePowerPill(device: device, deviceKey: deviceKey)];
    }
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

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.title,
    required this.child,
    required this.onTap,
  });

  final String title;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassyContainer(
      height: 84,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: _labelStyle),
          child,
        ],
      ),
    );
  }
}

/// An upright battery that fills to [level] when it first appears.
class _BatteryGlyph extends StatelessWidget {
  const _BatteryGlyph({required this.level});

  final double level;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: level),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        width: 16,
        height: 26,
        child: Column(
          children: [
            Container(
              width: 7,
              height: 3,
              decoration: const BoxDecoration(
                color: _brand,
                borderRadius: BorderRadius.vertical(top: Radius.circular(1.5)),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3.5),
                  border: Border.all(color: _brand, width: 2),
                ),
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: value,
                  widthFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _brand,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "+3" chip followed by three overlapping avatars.
class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.count});

  final int count;

  static const _faces = [
    'images/pfp1.png',
    'images/pfp2.png',
    'images/pfp3.png',
  ];
  static const _size = 28.0;
  static const _overlap = 10.0;

  @override
  Widget build(BuildContext context) {
    final shown = count.clamp(0, _faces.length);
    final extra = count - shown;
    final items = <Widget>[
      if (extra > 0)
        Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: _brand.withValues(alpha: 0.15)),
          ),
          child: Text(
            '+$extra',
            style: const TextStyle(
              fontSize: 12,
              color: _brand,
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      for (var i = 0; i < shown; i++)
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: ClipOval(
            child: Image.asset(
              _faces[i],
              package: 'godrej_one_sdk',
              fit: BoxFit.cover,
            ),
          ),
        ),
    ];

    return SizedBox(
      height: _size,
      width: _size + (items.length - 1) * (_size - _overlap),
      child: Stack(
        children: [
          for (var i = 0; i < items.length; i++)
            Positioned(
              left: i * (_size - _overlap),
              width: _size,
              height: _size,
              child: items[i],
            ),
        ],
      ),
    );
  }
}

class _LiveView extends StatelessWidget {
  const _LiveView({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return GlassyContainer(
      height: 150,
      width: double.infinity,
      title: title,
      subtitle: 'Live',
      subtitleIcon: Icons.circle,
      subtitleIconColor: const Color(0xFFEF4444),
      caption: 'Tap to expand',
      imageExists: true,
      imagePath: 'images/camera_dummy_img.png',
      mediaLayout: GlassyMediaLayout.panel,
      mediaWidthFactor: 0.58,
      onTap: () => showElegantToast(context, 'Full screen view coming soon'),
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
      target: _target(device.name),
      size: size,
      secondsLeft: states.secondsLeft(deviceKey),
      onUnlocked: () => states.unlock(deviceKey),
    );
  }

  /// "Main Door Lock" → "main door"; a model name like "GSL D1" is kept
  /// as written.
  static String _target(String name) {
    final lower = name.toLowerCase();
    return lower.endsWith(' lock')
        ? lower.substring(0, lower.length - 5)
        : name;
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

/// An info card's glyph: its product shot or icon, a status beside it, or
/// its readings' icons in a row.
class _InfoGlyph extends StatelessWidget {
  const _InfoGlyph({required this.card});

  final DeviceInfoCard card;

  @override
  Widget build(BuildContext context) {
    if (card.showDetailIcons) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          for (final stat in card.details)
            Badge(
              isLabelVisible: stat.dot != null,
              smallSize: 7,
              backgroundColor: stat.dot,
              child: Icon(stat.icon, color: _brand, size: 22),
            ),
        ],
      );
    }
    final image = card.image;
    final glyph = image != null
        ? Image.asset(
            image,
            package: 'godrej_one_sdk',
            height: 30,
            filterQuality: FilterQuality.medium,
          )
        : Icon(card.icon, color: _brand, size: 24);
    if (card.status == null) return glyph;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        glyph,
        const SizedBox(width: 10),
        if (card.statusDot != null) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: card.statusDot,
              shape: BoxShape.circle,
            ),
            child: const SizedBox.square(dimension: 8),
          ),
          const SizedBox(width: 5),
        ],
        Text(card.status!, style: _labelStyle.copyWith(fontSize: 13)),
      ],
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
