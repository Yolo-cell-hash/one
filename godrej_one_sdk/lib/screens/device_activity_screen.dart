import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/models/trail_device.dart';
import 'package:godrej_one_sdk/widgets/bar_metrics.dart';
import 'package:godrej_one_sdk/widgets/screen_header.dart';
import 'package:godrej_one_sdk/widgets/trail_widgets.dart';

/// One device's activity trail: a summary card for the device, then every
/// event it logged, by date — who, how, and when.
///
/// Pushed onto the current tab's own navigator, so the shell's
/// bottom bar stays in place above it.
class DeviceActivityScreen extends StatelessWidget {
  const DeviceActivityScreen({super.key, required this.device});

  final TrailDevice device;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    // Same formula HomeShell uses for its bar, so the last row always
    // scrolls clear of it.
    final barHeight = homeBarHeight(w);
    final gap = (w * 0.035).clamp(12.0, 18.0);

    final entries = trailOf([device], DateTime.now());

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          const ScreenHeader(title: 'Activity Trail'),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(
                top: 24,
                bottom: barHeight + media.padding.bottom + gap * 2,
              ),
              children: [
                _DeviceSummaryCard(device: device),
                const SizedBox(height: 12),
                if (entries.isEmpty) const TrailEmpty('No activity yet'),
                for (final (i, entry) in entries.indexed) ...[
                  if (i == 0 ||
                      !DateUtils.isSameDay(entries[i - 1].at, entry.at))
                    TrailDateHeading(entry.at),
                  TrailEventRow(
                    title: entry.event.actor,
                    detail: '${device.location} | ${entry.event.action}',
                    time: entry.event.formattedTime,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceSummaryCard extends StatelessWidget {
  const _DeviceSummaryCard({required this.device});

  final TrailDevice device;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TrailDeviceImage(device: device, width: 52, height: 76),
          const SizedBox(width: 36),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  device.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    color: Colors.black,
                    fontFamily: 'GEG',
                    package: 'godrej_one_sdk',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${device.location} | ${device.type}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF8E8E8E),
                    fontFamily: 'GEG',
                    package: 'godrej_one_sdk',
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
