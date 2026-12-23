import 'package:flutter/material.dart';

const _brand = Color(0xFF810055);
const _onBorder = Color(0xFF8DFC63);

/// Compact pill switch in the app's "active = green outline" language
/// (same as the AI-mode toggle on Customize): white track, brand-colored
/// thumb, and only the border changes color.
class SpaceToggle extends StatelessWidget {
  const SpaceToggle({super.key, required this.value, required this.onChanged});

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
