import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/widgets/profile_widgets.dart';

const _brand = Color(0xFF810055);

const _text = TextStyle(
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
  color: Colors.white,
);

/// The resident's photo (tap for Profile), "Hey name" and a one-line
/// [subtitle], with round [actions] on the right — the top of Home, Spaces
/// and each space's own page.
class GreetingHeader extends StatelessWidget {
  const GreetingHeader({
    super.key,
    required this.subtitle,
    this.actions = const [],
    this.bottom = 26,
  });

  final String subtitle;
  final List<Widget> actions;

  /// Space under the header.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final name = context.select<ProfileStore, String>((s) => s.user.name);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 26,
        20,
        bottom,
      ),
      child: Row(
        children: [
          const ProfileAvatar(size: 48),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hey $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text.copyWith(fontSize: 19),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text.copyWith(fontSize: 13.5),
                ),
              ],
            ),
          ),
          for (final action in actions) ...[const SizedBox(width: 10), action],
        ],
      ),
    );
  }
}

/// A pale round button in a page's header.
class HeaderButton extends StatelessWidget {
  const HeaderButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.color = const Color(0xFFE9C4DC),
  });

  /// Screen-reader name.
  final String label;

  /// `null` greys the button out.
  final VoidCallback? onTap;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: onTap == null ? 0.45 : 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A page with a [header] on the brand colour, and a white sheet with
/// rounded top corners under it — Home, Spaces and the chat with Gia.
class BrandSheetPage extends StatelessWidget {
  const BrandSheetPage({super.key, required this.header, required this.child});

  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _brand,
      child: Column(
        children: [
          header,
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: ColoredBox(
                // Not pure white, so the cards' shadows read against it.
                color: const Color(0xFFFAFAFA),
                child: SizedBox.expand(child: child),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
