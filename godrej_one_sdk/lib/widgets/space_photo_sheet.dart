import 'package:flutter/material.dart';

const _brand = Color(0xFF810055);

const _text = TextStyle(
  fontSize: 16,
  color: _brand,
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
);

enum SpacePhotoChoice { camera, gallery, reset }

/// Asks where the new photo of [name], a room or a device, should come from.
/// With a [resetLabel], also offers to drop its current one. `null` if the
/// resident backed out.
Future<SpacePhotoChoice?> showSpacePhotoSheet(
  BuildContext context, {
  required String name,
  String? resetLabel,
}) {
  return showModalBottomSheet<SpacePhotoChoice>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SpacePhotoSheet(name: name, resetLabel: resetLabel),
  );
}

class _SpacePhotoSheet extends StatelessWidget {
  const _SpacePhotoSheet({required this.name, this.resetLabel});

  final String name;
  final String? resetLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6D6D6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: Text(
                'Change $name photo',
                style: _text.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const _Option(
              icon: Icons.photo_camera_outlined,
              label: 'Take a photo',
              choice: SpacePhotoChoice.camera,
            ),
            const _Option(
              icon: Icons.photo_library_outlined,
              label: 'Choose from gallery',
              choice: SpacePhotoChoice.gallery,
            ),
            if (resetLabel case final label?)
              _Option(
                icon: Icons.restore_rounded,
                label: label,
                choice: SpacePhotoChoice.reset,
              ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.label,
    required this.choice,
  });

  final IconData icon;
  final String label;
  final SpacePhotoChoice choice;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).pop(choice),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: _brand, size: 24),
              const SizedBox(width: 16),
              Expanded(child: Text(label, style: _text)),
            ],
          ),
        ),
      ),
    );
  }
}
