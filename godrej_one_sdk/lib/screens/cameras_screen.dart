import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/widgets/camera_layout.dart';

/// All the home's cameras in one picture, two by two: where the landing
/// page's camera button leads. A single camera opens on its own page, from
/// wherever its device is listed.
class CamerasScreen extends StatelessWidget {
  const CamerasScreen({super.key});

  /// Placeholder views until the cameras stream.
  static const _views = [
    ('Driveway', 'images/cameras/driveway.jpg'),
    ('Front garden', 'images/cameras/front_garden.jpg'),
    ('Street', 'images/cameras/street.jpg'),
    ('Gate', 'images/cameras/gate.jpg'),
  ];

  @override
  Widget build(BuildContext context) {
    Widget row(int start) => Row(
      spacing: 5,
      children: [
        for (final (label, image) in _views.skip(start).take(2))
          Expanded(
            child: CameraFeed(
              image: image,
              label: '$label camera',
              aspectRatio: 173.5 / 115,
            ),
          ),
      ],
    );
    return CameraLayout(
      title: 'Connected Camera',
      place: 'Around the house',
      picture: Column(spacing: 5, children: [row(0), row(2)]),
    );
  }
}
