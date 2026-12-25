import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/models/trail_device.dart';
import 'package:godrej_one_sdk/screens/device_activity_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/soft_tile.dart';

const _brand = Color(0xFF810055);

/// A tile on a device's page: a title over a glyph.
class DeviceAction {
  const DeviceAction({
    required this.title,
    required this.glyph,
    required this.onTap,
  });

  final String title;
  final Widget glyph;
  final VoidCallback onTap;
}

/// "Manage User" and "Activity Trail": the last row of the tiles on the page
/// of a lock, a camera or a video door phone.
List<DeviceAction> accessActions(BuildContext context, SpaceDevice device) {
  final trail = demoTrailDevices
      .where((d) => d.id == device.trailDeviceId)
      .firstOrNull;
  return [
    DeviceAction(
      title: 'Manage User',
      glyph: AvatarStack(count: device.userCount),
      onTap: () => showElegantToast(context, 'User management coming soon'),
    ),
    DeviceAction(
      title: 'Activity Trail',
      glyph: const Icon(Icons.access_time_filled, color: _brand, size: 24),
      onTap: () => trail == null
          ? showElegantToast(context, 'Activity trail coming soon')
          : Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DeviceActivityScreen(device: trail),
              ),
            ),
    ),
  ];
}

/// [actions] as equal tiles, two to a row: frosted [glass] over a photo, or
/// the soft grey cards of a white page.
class DeviceActionGrid extends StatelessWidget {
  const DeviceActionGrid({super.key, required this.actions, this.glass = true});

  final List<DeviceAction> actions;
  final bool glass;

  static const _gap = 9.0;

  /// The soft cards need room under them for their shadow.
  static const _softRowGap = 12.0;

  Widget _tile(int i) => Expanded(
    child: i < actions.length
        ? _DeviceTile(action: actions[i], glass: glass)
        : const SizedBox(),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: glass ? _gap : _softRowGap,
      children: [
        for (var i = 0; i < actions.length; i += 2)
          Row(spacing: _gap, children: [_tile(i), _tile(i + 1)]),
      ],
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.action, required this.glass});

  final DeviceAction action;
  final bool glass;

  static const _height = 87.0;

  @override
  Widget build(BuildContext context) {
    final face = DeviceActionFace(action);
    return Semantics(
      container: true,
      button: true,
      label: action.title,
      onTap: action.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: action.onTap,
        child: SizedBox(
          height: _height,
          child: glass
              ? GlassFace(child: face)
              : SoftTile(height: _height, child: face),
        ),
      ),
    );
  }
}

/// What a tile shows, for one laid out on its own.
class DeviceActionFace extends StatelessWidget {
  const DeviceActionFace(this.action, {super.key});

  final DeviceAction action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // A long title shrinks to fit a narrow tile, rather than being cut.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              action.title,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 15,
                color: _brand,
                fontFamily: 'GEG',
                package: 'godrej_one_sdk',
              ),
            ),
          ),
          const SizedBox(height: 7),
          // Every glyph is centred on the same line, whatever its size.
          SizedBox(height: 28, child: Center(child: action.glyph)),
        ],
      ),
    );
  }
}

/// Bright frosted glass with a white rim, which reads on any photo.
class GlassFace extends StatelessWidget {
  const GlassFace({super.key, required this.child, this.radius = 30});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return ClipRSuperellipse(
      borderRadius: corners,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: const Color(0xE3FBFAFA),
            shape: RoundedSuperellipseBorder(
              borderRadius: corners,
              side: const BorderSide(color: Color(0xE6FFFFFF)),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// One of the design's icons, by its name in `images/svgs`.
class DeviceGlyph extends StatelessWidget {
  const DeviceGlyph(this.name, {super.key, this.width, this.height});

  final String name;
  final double? width, height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'images/svgs/$name.svg',
    package: 'godrej_one_sdk',
    width: width,
    height: height,
  );
}

/// An upright battery that fills to [level] when it first appears.
class BatteryGlyph extends StatelessWidget {
  const BatteryGlyph({super.key, required this.level});

  final double level;

  static const _edge = 1.4;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: level),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        width: 13,
        height: 23,
        child: Column(
          spacing: 0.8,
          children: [
            const DecoratedBox(
              decoration: ShapeDecoration(
                color: _brand,
                shape: StadiumBorder(),
              ),
              child: SizedBox(width: 6.4, height: 1.9),
            ),
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3.4),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3.4),
                  border: Border.all(color: _brand, width: _edge),
                ),
                // Fills only the room inside the edge, so a low battery
                // doesn't hide behind it.
                padding: const EdgeInsets.all(_edge - 0.2),
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: value,
                  widthFactor: 1,
                  child: const ColoredBox(color: _brand),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The people with access: up to three faces, behind a "+3" for the rest.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.count});

  final int count;

  static const _faces = [
    'images/pfp1.png',
    'images/pfp2.png',
    'images/pfp3.png',
  ];
  static const _size = 28.0;
  static const _step = 14.7;

  @override
  Widget build(BuildContext context) {
    final shown = count.clamp(0, _faces.length);
    final extra = count - shown;
    final items = <Widget>[
      if (extra > 0)
        Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF1E6EE),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white),
          ),
          child: Text(
            '+$extra',
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              fontSize: 15,
              height: 1,
              color: _brand,
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
            ),
          ),
        ),
      for (final face in _faces.take(shown))
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white),
          ),
          child: Image.asset(
            face,
            package: 'godrej_one_sdk',
            fit: BoxFit.cover,
          ),
        ),
    ];
    if (items.isEmpty) {
      return const Icon(Icons.group_rounded, color: _brand, size: 25);
    }

    return SizedBox(
      height: _size,
      width: _size + (items.length - 1) * _step,
      child: Stack(
        children: [
          // The first lies on top of the ones after it.
          for (var i = items.length - 1; i >= 0; i--)
            Positioned(
              left: i * _step,
              width: _size,
              height: _size,
              child: items[i],
            ),
        ],
      ),
    );
  }
}
