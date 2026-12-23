import 'package:flutter/material.dart';

/// Centered brand-colored page title — the top of the plain white pages
/// (Activity Trail, Devices, and the pages behind Profile's rows).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Fixed top inset and height, so titles sit at the same height when
      // switching tabs.
      padding: const EdgeInsets.only(top: 85, left: 30, right: 30),
      child: SizedBox(
        height: 38,
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              color: Color(0xFF810055),
              fontFamily: 'GEG',
              package: 'godrej_one_sdk',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
