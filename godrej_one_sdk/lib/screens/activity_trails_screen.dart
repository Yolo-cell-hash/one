import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/models/trail_device.dart';
import 'package:godrej_one_sdk/screens/device_activity_screen.dart';
import 'package:godrej_one_sdk/service/account_devices.dart';
import 'package:godrej_one_sdk/widgets/bar_metrics.dart';
import 'package:godrej_one_sdk/widgets/screen_header.dart';
import 'package:godrej_one_sdk/widgets/search_bar_widget.dart';
import 'package:godrej_one_sdk/widgets/tab_navigator.dart';
import 'package:godrej_one_sdk/widgets/trail_widgets.dart';

const _brand = Color(0xFF810055);

const _text = TextStyle(fontFamily: 'GEG', package: 'godrej_one_sdk');

/// The "Activity Trails" tab: everything that happened across the home,
/// newest first, by date. Tapping an event opens its device's own trail.
class ActivityTrailsScreen extends StatelessWidget {
  const ActivityTrailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabNavigator(tabId: 'activity_trails', root: _TrailPage());
  }
}

/// The "Date" chip's choices, as a span of days back from today.
enum _DateRange {
  today('Today', 0, 0),
  yesterday('Yesterday', 1, 1),
  week('Last 7 days', 0, 6);

  const _DateRange(this.label, this.from, this.to);

  final String label;
  final int from;
  final int to;

  bool contains(DateTime day, DateTime now) {
    final ago = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
    return ago >= from && ago <= to;
  }
}

class _TrailPage extends StatefulWidget {
  const _TrailPage();

  @override
  State<_TrailPage> createState() => _TrailPageState();
}

class _TrailPageState extends State<_TrailPage> {
  String _query = '';
  _DateRange? _range;

  /// One of the rooms on My Spaces, by id.
  String? _space;

  /// The device chips share one choice: a whole [DeviceCategory], or one of
  /// its devices by id.
  DeviceCategory? _category;
  String? _deviceId;

  bool _shows(TrailEntry entry, DateTime now) =>
      entry.device.matches(_query) &&
      (_range?.contains(entry.at, now) ?? true) &&
      (_space == null || listedSpaceOf(entry.device.id) == _space) &&
      (_category == null || entry.device.category == _category) &&
      (_deviceId == null || entry.device.id == _deviceId);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    // Same formulas HomeShell uses for its bar, so the last row always
    // scrolls clear of it.
    final barHeight = homeBarHeight(w);
    final gap = (w * 0.035).clamp(12.0, 18.0);

    final now = DateTime.now();
    final devices = [
      for (final device in watchAccountDevices(context))
        if (device.events.isNotEmpty) device,
    ];
    final entries = [
      for (final entry in trailOf(devices, now))
        if (_shows(entry, now)) entry,
    ];

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          const ScreenHeader(title: 'Activity Trail'),
          const SizedBox(height: 25),
          SearchBarWidget(
            labelText: 'Search Devices',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 22),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Row(
              spacing: 12,
              children: [
                _FilterChip<_DateRange>(
                  label: 'Date',
                  all: 'Any date',
                  options: {
                    for (final range in _DateRange.values) range: range.label,
                  },
                  selected: _range,
                  onSelected: (range) => setState(() => _range = range),
                ),
                _FilterChip<String>(
                  label: 'Spaces',
                  all: 'All spaces',
                  options: {
                    for (final space in listedSpaces) space.id: space.label,
                  },
                  selected: _space,
                  onSelected: (space) => setState(() => _space = space),
                ),
                for (final category in DeviceCategory.values)
                  if (devices.any((d) => d.category == category))
                    _FilterChip<String>(
                      label: category.label,
                      all: 'Any device',
                      // Every device of the kind, then each one.
                      options: {
                        '': 'All ${category.label.toLowerCase()}',
                        for (final device in devices)
                          if (device.category == category)
                            device.id: device.name,
                      },
                      selected: _category == category ? _deviceId ?? '' : null,
                      onSelected: (id) => setState(() {
                        _category = id == null ? null : category;
                        _deviceId = id == null || id.isEmpty ? null : id;
                      }),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: entries.isEmpty
                ? const TrailEmpty('No activity found')
                : ListView.builder(
                    padding: EdgeInsets.only(
                      bottom: barHeight + media.padding.bottom + gap * 2,
                    ),
                    itemCount: entries.length,
                    itemBuilder: (context, i) {
                      final (:device, :event, :at) = entries[i];
                      final newDay =
                          i == 0 || !DateUtils.isSameDay(entries[i - 1].at, at);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (newDay) TrailDateHeading(at),
                          TrailEventRow(
                            device: device,
                            title: device.name,
                            detail:
                                '${event.actor} | ${device.location} | '
                                '${event.action}',
                            time: event.formattedTime,
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      DeviceActivityScreen(device: device),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// An outlined pill with a ▼ that opens a menu of [options], with [all] on
/// top to clear it. While something is picked it shows that, outlined in
/// the brand colour.
class _FilterChip<T extends Object> extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.all,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final String all;
  final Map<T, String> options;
  final T? selected;
  final ValueChanged<T?> onSelected;

  PopupMenuItem<(T?,)> _item(T? value, String label) => PopupMenuItem(
    value: (value,),
    height: 44,
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: _text.copyWith(
              fontSize: 15,
              color: value == selected ? _brand : Colors.black,
            ),
          ),
        ),
        if (value == selected) ...[
          const SizedBox(width: 12),
          const Icon(Icons.check_rounded, size: 18, color: _brand),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final active = selected != null;
    return PopupMenuButton<(T?,)>(
      tooltip: '$label filter',
      useRootNavigator: true,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (choice) => onSelected(choice.$1),
      itemBuilder: (_) => [
        _item(null, all),
        for (final option in options.entries) _item(option.key, option.value),
      ],
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(16, 7, 10, 7),
        decoration: BoxDecoration(
          color: active ? _brand.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? _brand : const Color(0xFFDEDEDE),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Text(
              active ? options[selected] ?? label : label,
              style: _text.copyWith(
                fontSize: 14.5,
                color: active ? _brand : Colors.black,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down_rounded, color: _brand, size: 26),
          ],
        ),
      ),
    );
  }
}
