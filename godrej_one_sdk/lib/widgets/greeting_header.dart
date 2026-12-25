import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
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
    return _HeaderRow(
      title: 'Hey $name',
      subtitle: subtitle,
      actions: actions,
      right: 20,
      bottom: bottom,
    );
  }
}

/// The top of a device's own page: its name and room in place of the
/// greeting, and buttons for its photo and settings.
class DeviceHeader extends StatelessWidget {
  const DeviceHeader({
    super.key,
    required this.title,
    required this.place,
    this.onChangePhoto,
  });

  final String title, place;

  /// `null` for a page without a photo to change.
  final VoidCallback? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    HeaderButton button(String label, String icon, double w, VoidCallback tap) {
      return HeaderButton(
        label: label,
        size: 34,
        color: const Color(0xFFDDBAD1),
        rim: true,
        onTap: tap,
        child: SvgPicture.asset(
          'images/svgs/$icon.svg',
          package: 'godrej_one_sdk',
          width: w,
        ),
      );
    }

    return _HeaderRow(
      title: title,
      subtitle: place,
      lightSubtitle: true,
      right: 16,
      bottom: 26,
      actions: [
        if (onChangePhoto case final change?)
          button('Change photo', 'camera_filled', 18, change),
        button(
          'Settings',
          'gear',
          19,
          () => showElegantToast(context, '$title settings coming soon'),
        ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.title,
    required this.subtitle,
    required this.actions,
    required this.right,
    required this.bottom,
    this.lightSubtitle = false,
  });

  final String title, subtitle;

  /// Thinner, and closer under the title.
  final bool lightSubtitle;
  final List<Widget> actions;
  final double right, bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 26,
        right,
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
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text.copyWith(fontSize: 19),
                ),
                SizedBox(height: lightSubtitle ? 0 : 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: lightSubtitle
                      ? _text.copyWith(
                          fontSize: 13.5,
                          height: 1.1,
                          fontWeight: FontWeight.w300,
                        )
                      : _text.copyWith(fontSize: 13.5),
                ),
                if (lightSubtitle) const SizedBox(height: 6),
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
    this.size = 36,
    this.rim = false,
  });

  /// Screen-reader name.
  final String label;

  /// `null` greys the button out.
  final VoidCallback? onTap;
  final Color color;
  final double size;

  /// A fine white edge.
  final bool rim;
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
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: rim ? Border.all(color: Colors.white, width: 0.8) : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A page with a [header] on the brand colour, and a white sheet with
/// rounded top corners under it — Home, Spaces, the chat with Gia and the
/// devices' own pages.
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
