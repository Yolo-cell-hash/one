import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/profile_widgets.dart';

const _brand = Color(0xFF810055);
const _removeRed = Color(0xFFFF3B30);

const _text = TextStyle(
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
  color: _brand,
);

/// Shows [card] centred over the softly blurred screen; resolves to what the
/// card pops.
Future<T?> showAppDialog<T>(BuildContext context, Widget card) {
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: card,
          ),
        ),
      ),
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.95, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// The two buttons at a dialog's foot: Cancel, then [confirmLabel].
class DialogButtons extends StatelessWidget {
  const DialogButtons({
    super.key,
    required this.confirmLabel,
    required this.onConfirm,
    this.destructive = false,
  });

  final String confirmLabel;
  final VoidCallback onConfirm;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? _removeRed : _brand;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 18,
      children: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: _brand,
            side: const BorderSide(color: _brand),
            shape: const StadiumBorder(),
            minimumSize: const Size(110, 40),
          ),
          child: Text('Cancel', style: _text.copyWith(fontSize: 15)),
        ),
        FilledButton(
          onPressed: onConfirm,
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            minimumSize: const Size(110, 40),
          ),
          child: Text(
            confirmLabel,
            style: _text.copyWith(fontSize: 15, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// A confirmation: soft (brand) for reversible actions, or [destructive]
/// (red) for ones that can't be undone. Pops `true` to go ahead.
class ConfirmCard extends StatelessWidget {
  const ConfirmCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? _removeRed : _brand;
    return SoftCard(
      radius: 30,
      color: const Color(0xFFF7F7F7),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: destructive ? 0.12 : 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: _text.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: destructive ? _removeRed : _brand,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _text.copyWith(fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 20),
            DialogButtons(
              confirmLabel: confirmLabel,
              destructive: destructive,
              onConfirm: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}

/// One text field with Cancel and [confirmLabel]. Pops the trimmed text,
/// or null.
class TextInputCard extends StatefulWidget {
  const TextInputCard({
    super.key,
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.emptyError,
    this.initial = '',
  });

  final String title;
  final String label;
  final String confirmLabel;

  /// Toast shown when the field is left empty.
  final String emptyError;
  final String initial;

  @override
  State<TextInputCard> createState() => _TextInputCardState();
}

class _TextInputCardState extends State<TextInputCard> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      showElegantToast(context, widget.emptyError);
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: 30,
      color: const Color(0xFFF7F7F7),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              style: _text.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            OutlinedField(
              label: widget.label,
              controller: _controller,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 20),
            DialogButtons(confirmLabel: widget.confirmLabel, onConfirm: _save),
          ],
        ),
      ),
    );
  }
}
