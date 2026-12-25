import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/device_actions.dart';

const _red = Color(0xFFFF3B30);

/// Who's at the door, in a frame of frosted glass, with a button to take a
/// photo of them; a still stands in for the live picture for now.
///
/// As wide as it's given, or as wide as its height allows.
class DoorbellPicture extends StatelessWidget {
  const DoorbellPicture({super.key, required this.image, required this.label});

  final String image;

  /// Screen-reader name.
  final String label;

  static const _frame = 5.0;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 353 / 206,
      child: GlassFace(
        radius: 29,
        child: Padding(
          padding: const EdgeInsets.all(_frame),
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(29 - _frame),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  image,
                  package: 'godrej_one_sdk',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  semanticLabel: label,
                ),
                const Positioned(left: 14, top: 15, child: _Recording()),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: _CaptureButton(
                    onTap: () =>
                        showElegantToast(context, 'Capture coming soon'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Recording extends StatelessWidget {
  const _Recording();

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 3,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(color: _red, shape: BoxShape.circle),
          child: SizedBox.square(dimension: 10),
        ),
        Text(
          'Rec',
          semanticsLabel: 'Recording',
          style: const TextStyle(
            fontSize: 10,
            color: _red,
            fontFamily: 'GEG',
            package: 'godrej_one_sdk',
          ),
        ),
      ],
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Capture',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xDBEFEEEC),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white),
          ),
          child: const DeviceGlyph('capture', width: 21),
        ),
      ),
    );
  }
}
