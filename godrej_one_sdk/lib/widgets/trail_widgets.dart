import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/models/trail_device.dart';

const _brand = Color(0xFF810055);
const _grey = Color(0xFF8E8E8E);

const _text = TextStyle(fontFamily: 'GEG', package: 'godrej_one_sdk');

/// A device's product shot, or its glyph, in a fixed slot so the text
/// beside it lines up down a list whatever the shot's proportions.
class TrailDeviceImage extends StatelessWidget {
  const TrailDeviceImage({
    super.key,
    required this.device,
    this.width = 34,
    this.height = 46,
  });

  final TrailDevice device;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final image = device.image;
    return SizedBox(
      width: width,
      height: height,
      child: image != null
          ? Image.asset(image, package: 'godrej_one_sdk', fit: BoxFit.contain)
          : Icon(device.icon, color: _brand, size: width * 0.9),
    );
  }
}

/// The grey date over a day's events — "22nd December 2026".
class TrailDateHeading extends StatelessWidget {
  const TrailDateHeading(this.date, {super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 14, 28, 8),
      child: Text(
        trailDate(date),
        style: _text.copyWith(
          fontSize: 17,
          color: _grey,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// One event: a bold [title] over a grey [detail] line, with the time in
/// italics at the right, and optionally the device's picture at the left.
class TrailEventRow extends StatelessWidget {
  const TrailEventRow({
    super.key,
    required this.title,
    required this.detail,
    required this.time,
    this.device,
    this.onTap,
  });

  final String title;
  final String detail;
  final String time;
  final TrailDevice? device;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 24, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (device case final device?) ...[
              TrailDeviceImage(device: device),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _text.copyWith(
                            fontSize: 17,
                            color: Colors.black,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        time,
                        style: _text.copyWith(
                          fontSize: 13.5,
                          color: _grey,
                          fontWeight: FontWeight.w300,
                          fontStyle: FontStyle.italic,
                          // Keeps the times lined up down the column.
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _text.copyWith(
                      fontSize: 13.5,
                      height: 1.35,
                      color: _grey,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A grey line in place of an empty list.
class TrailEmpty extends StatelessWidget {
  const TrailEmpty(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 40, 40, 0),
      child: Align(
        alignment: Alignment.topCenter,
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: _text.copyWith(
            fontSize: 15,
            color: _grey,
            fontWeight: FontWeight.w300,
          ),
        ),
      ),
    );
  }
}
