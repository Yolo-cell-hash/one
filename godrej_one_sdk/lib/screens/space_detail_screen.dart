import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/models/photo.dart';
import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/bar_metrics.dart';
import 'package:godrej_one_sdk/widgets/device_control_panel.dart';
import 'package:godrej_one_sdk/widgets/glassy_container.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';
import 'package:godrej_one_sdk/widgets/space_photo_sheet.dart';

const _brand = Color(0xFF810055);
const _onBorder = Color(0xFF8DFC63);

const _cardText = TextStyle(
  color: _brand,
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
);

/// One room's page: its photo full-bleed behind everything, the room's name
/// and device count, a master switch, and a swipeable row of its devices.
/// Tapping a device swaps the bottom half for its [DeviceControlPanel]
/// while the photo and header stay put.
///
/// Pushed onto the My Spaces tab's own navigator, so the shell's bottom bar
/// stays in place above it.
class SpaceDetailScreen extends StatefulWidget {
  const SpaceDetailScreen({super.key, required this.space, this.initialDevice});

  final Space space;

  /// Opens straight onto this device's controls (deep links from Home).
  final SpaceDevice? initialDevice;

  /// Pushes [spaceId]'s page onto the nearest navigator — in a tab, that's
  /// the tab's own, so it opens over the current tab and back returns to
  /// it. With [deviceName], opens straight onto that device's controls.
  /// With [animate] off it appears at once — for arriving somewhere directly,
  /// rather than Home sliding away first; back still animates.
  static void open(
    BuildContext context, {
    required String spaceId,
    String? deviceName,
    bool animate = true,
  }) {
    final page = forDevice(spaceId: spaceId, deviceName: deviceName);
    if (page == null) return;
    Widget builder(BuildContext _) => page;
    Navigator.of(context).push(
      animate
          ? MaterialPageRoute<void>(builder: builder)
          : _InstantOpenRoute<void>(builder: builder),
    );
  }

  /// [spaceId]'s page, opened onto [deviceName] when given — for callers
  /// that push it with a transition of their own. `null` for an unknown
  /// space.
  static SpaceDetailScreen? forDevice({
    required String spaceId,
    String? deviceName,
  }) {
    final space = demoSpaces.where((s) => s.id == spaceId).firstOrNull;
    if (space == null) return null;
    final device = space.devices
        .where((d) => d.name == deviceName && !d.comingSoon)
        .firstOrNull;
    return SpaceDetailScreen(space: space, initialDevice: device);
  }

  @override
  State<SpaceDetailScreen> createState() => _SpaceDetailScreenState();
}

/// Shows its page immediately, and leaves with the usual back transition.
class _InstantOpenRoute<T> extends MaterialPageRoute<T> {
  _InstantOpenRoute({required super.builder});

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);
}

class _SpaceDetailScreenState extends State<SpaceDetailScreen> {
  bool _isOn = true;

  /// The device whose controls are showing; `null` shows the room
  /// overview.
  late SpaceDevice? _device = widget.initialDevice;

  /// Lets the resident replace the photo behind the page. With a device's
  /// controls open it's that device's alone; otherwise it's the room's, on
  /// its card and behind all its devices too.
  Future<void> _changePhoto() async {
    final store = context.read<ProfileStore>();
    final room = demoSpaces.firstWhere((s) => s.id == widget.space.listedId);
    final device = _device;
    final deviceKey = device == null ? null : widget.space.photoKeyOf(device);
    final name = device?.cardTitle ?? room.label;
    final current = deviceKey == null
        ? store.spacePhoto(room.id)
        : store.devicePhoto(deviceKey);
    // What the device goes back to without a photo of its own.
    final followsRoom =
        device != null &&
        (device.backdrop == null || store.spacePhoto(room.id) != null);
    void setPhoto(String? photo) => deviceKey == null
        ? store.setSpacePhoto(
            room.id,
            photo,
            deviceKeys: devicePhotoKeysIn(room.id),
          )
        : store.setDevicePhoto(deviceKey, photo);

    final choice = await showSpacePhotoSheet(
      context,
      name: name,
      resetLabel: current == null
          ? null
          : followsRoom
          ? 'Use the ${room.label} photo'
          : 'Use the original photo',
    );
    if (choice == null) return;
    String? message;
    if (choice == SpacePhotoChoice.reset) {
      setPhoto(null);
      message = followsRoom
          ? '$name now shows the ${room.label} photo'
          : 'Original photo restored';
    } else {
      final fromCamera = choice == SpacePhotoChoice.camera;
      try {
        final photo = await store.pickPhoto(
          fromCamera ? ImageSource.camera : ImageSource.gallery,
          camera: CameraDevice.rear,
        );
        if (photo == null) return;
        // Ready to draw before it's swapped in, so the page never goes dark.
        if (mounted) await precacheImage(photoImage(photo), context);
        setPhoto(photo);
        message = '$name photo updated';
      } catch (_) {
        message = fromCamera
            ? "Couldn't open the camera"
            : "Couldn't open the gallery";
      }
    }
    if (mounted) showElegantToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    // Same formulas HomeShell uses for its bar, so the device row always
    // sits just above it.
    final barHeight = homeBarHeight(w);
    final gap = (w * 0.035).clamp(12.0, 18.0);
    final cardHeight = (w * 0.3).clamp(108.0, 130.0);

    final space = widget.space;
    final count = space.devices.length;
    final device = _device;
    // The device's own photo, or else the room's.
    final photo =
        context.select<ProfileStore, String?>(
          (store) =>
              (device == null
                  ? null
                  : store.devicePhoto(space.photoKeyOf(device))) ??
              store.spacePhoto(space.listedId),
        ) ??
        device?.backdrop ??
        space.image;

    // Back (button or gesture) first closes an open device, then leaves
    // the room.
    return PopScope(
      // Opened straight onto a device (from Home)? Back returns there,
      // rather than stepping through the room overview first.
      canPop: device == null || device == widget.initialDevice,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _device = null);
      },
      child: Material(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Image(
                image: photoImage(photo),
                key: ValueKey(photo),
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                gaplessPlayback: true,
              ),
            ),
            // Soft scrims so the white header and room name stay legible on
            // bright photos.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x59000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0x4D000000),
                  ],
                  stops: [0, 0.22, 0.55, 0.85],
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GreetingHeader(
                  subtitle: 'Your space',
                  bottom: 12,
                  actions: [
                    HeaderButton(
                      label: 'Change photo',
                      color: Colors.white.withValues(alpha: 0.8),
                      onTap: _changePhoto,
                      child: SvgPicture.asset(
                        'images/svgs/camera.svg',
                        package: 'godrej_one_sdk',
                        width: 21,
                      ),
                    ),
                  ],
                ),
                // Same backdrop and header either way — only this part swaps
                // between the room overview and the selected device's
                // controls. It has all the room under the header: the
                // overview sits at its foot, a lock centres its unlock
                // button in it.
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.bottomCenter,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.06),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: device == null
                        ? Column(
                            key: const ValueKey('overview'),
                            // Only as tall as its content, so the switcher
                            // can sit it at the foot of the page.
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 17,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            space.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 26,
                                              color: Colors.white,
                                              fontFamily: 'GEG',
                                              package: 'godrej_one_sdk',
                                              fontWeight: FontWeight.w700,
                                              shadows: [
                                                Shadow(
                                                  color: Colors.black38,
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '$count ${count == 1 ? 'device' : 'devices'}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              color: Colors.white,
                                              fontFamily: 'GEG',
                                              package: 'godrej_one_sdk',
                                              shadows: [
                                                Shadow(
                                                  color: Colors.black38,
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Sits level with the room name, as in the design.
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 30,
                                      ),
                                      child: _SpaceToggle(
                                        value: _isOn,
                                        onChanged: (value) =>
                                            setState(() => _isOn = value),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: cardHeight,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  // Room for the cards' soft shadows.
                                  clipBehavior: Clip.none,
                                  itemCount: count + 1,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 10),
                                  itemBuilder: (context, i) => i == 0
                                      ? _AddDeviceCard(height: cardHeight)
                                      : _DeviceCard(
                                          device: space.devices[i - 1],
                                          height: cardHeight,
                                          width: cardHeight * 1.45,
                                          isOn: _isOn,
                                          onTap: () {
                                            final tapped = space.devices[i - 1];
                                            if (tapped.comingSoon) {
                                              showElegantToast(
                                                context,
                                                '${tapped.name} coming soon',
                                              );
                                              return;
                                            }
                                            setState(() => _device = tapped);
                                          },
                                        ),
                                ),
                              ),
                            ],
                          )
                        : Padding(
                            key: ValueKey(device),
                            padding: const EdgeInsets.symmetric(horizontal: 17),
                            child: DeviceControlPanel(device: device),
                          ),
                  ),
                ),
                SizedBox(height: barHeight + media.padding.bottom + gap * 1.5),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddDeviceCard extends StatelessWidget {
  const _AddDeviceCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return GlassyContainer(
      width: height * 0.55,
      height: height,
      padding: EdgeInsets.zero,
      onTap: () => showElegantToast(context, 'Adding devices coming soon'),
      child: const Center(child: Icon(Icons.add, size: 30, color: _brand)),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.height,
    required this.width,
    required this.isOn,
    required this.onTap,
  });

  final SpaceDevice device;
  final double height, width;
  final VoidCallback onTap;

  /// The room's master switch — off fades the devices.
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final image = device.image;

    return GlassyContainer(
      width: width,
      height: height,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: isOn ? 1 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: Stack(
          children: [
            Positioned(
              right: 16,
              top: 0,
              bottom: 0,
              child: image != null
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: width * device.imageWidthFactor,
                          maxHeight: height * device.imageHeightFactor,
                        ),
                        child: Image.asset(
                          image,
                          package: 'godrej_one_sdk',
                          fit: BoxFit.contain,
                          alignment: Alignment.centerRight,
                        ),
                      ),
                    )
                  : Icon(device.icon, size: 40, color: _brand),
            ),
            Positioned(
              left: 15,
              top: 15,
              width: width * 0.56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.cardTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _cardText.copyWith(fontSize: 15.5, height: 1.2),
                  ),
                  if (device.place case final place?) ...[
                    const SizedBox(height: 4),
                    Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _cardText.copyWith(fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact pill switch in the app's "active = green outline" language
/// (same as the AI-mode toggle on Customize): white track, brand-colored
/// thumb, and only the border changes color.
class _SpaceToggle extends StatelessWidget {
  const _SpaceToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: 40,
        height: 22,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value ? _onBorder : const Color(0xFFD9D9D9),
            width: value ? 2 : 1,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: _brand, shape: BoxShape.circle),
            child: SizedBox(width: 14, height: 14),
          ),
        ),
      ),
    );
  }
}
