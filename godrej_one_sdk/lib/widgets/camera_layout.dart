import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/bar_metrics.dart';
import 'package:godrej_one_sdk/widgets/device_actions.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';

/// A camera page: the picture at the top of a white sheet, and its tiles at
/// the foot — [cameraActions], then any of the page's own.
class CameraLayout extends StatelessWidget {
  const CameraLayout({
    super.key,
    required this.title,
    required this.place,
    required this.picture,
    this.actions = const [],
  });

  final String title, place;
  final Widget picture;
  final List<DeviceAction> actions;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    // Same formulas HomeShell uses for its bar, so the tiles always sit
    // just above it.
    final barHeight = homeBarHeight(w);
    final gap = (w * 0.035).clamp(12.0, 18.0);
    return BrandSheetPage(
      header: DeviceHeader(title: title, place: place),
      child: CustomScrollView(
        slivers: [
          // Fills the sheet, and scrolls where that's too short for it.
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                17,
                18,
                17,
                barHeight + media.padding.bottom + gap * 1.5,
              ),
              child: Column(
                children: [
                  picture,
                  const SizedBox(height: 24),
                  const Spacer(),
                  DeviceActionGrid(
                    glass: false,
                    actions: [...cameraActions(context), ...actions],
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

/// What every camera page offers, for one camera or all of them.
List<DeviceAction> cameraActions(BuildContext context) {
  void soon(String what) => showElegantToast(context, '$what coming soon');
  return [
    DeviceAction(
      title: 'Capture',
      glyph: const DeviceGlyph('camera', width: 23),
      onTap: () => soon('Capture'),
    ),
    DeviceAction(
      title: 'Record',
      glyph: const DeviceGlyph('record', width: 22),
      onTap: () => soon('Recording'),
    ),
    DeviceAction(
      title: 'Speak',
      glyph: const DeviceGlyph('two_way_talk', height: 28),
      onTap: () => soon('Two-way talk'),
    ),
    DeviceAction(
      title: 'SOS',
      glyph: const DeviceGlyph('sos', width: 25),
      onTap: () => soon('SOS'),
    ),
  ];
}

/// What a camera sees; a still stands in for the live picture for now.
class CameraFeed extends StatelessWidget {
  const CameraFeed({
    super.key,
    required this.image,
    required this.label,
    this.aspectRatio = 352 / 222,
  });

  final String image;

  /// Screen-reader name.
  final String label;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          image,
          package: 'godrej_one_sdk',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          semanticLabel: label,
        ),
      ),
    );
  }
}
