import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';
import 'package:godrej_one_sdk/widgets/tab_navigator.dart';

const _brand = Color(0xFF810055);

/// The "My Spaces" tab: a grid of the home's rooms; tapping one opens its
/// [SpaceDetailScreen] inside the tab.
class MySpacesScreen extends StatelessWidget {
  const MySpacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabNavigator(tabId: 'my_space', root: _SpacesGridPage());
  }
}

class _SpacesGridPage extends StatelessWidget {
  const _SpacesGridPage();

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    // Same formulas HomeShell uses for its bar, so the last row always
    // scrolls clear of it.
    final barHeight = (w * 0.19).clamp(66.0, 84.0);
    final gap = (w * 0.035).clamp(12.0, 18.0);

    return BrandSheetPage(
      header: const GreetingHeader(subtitle: 'Your Spaces'),
      child: GridView(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisExtent: 170,
          mainAxisSpacing: 24,
          crossAxisSpacing: 16,
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          barHeight + media.padding.bottom + gap * 2 + 8,
        ),
        children: [
          for (final space in demoSpaces)
            if (space.thumbnail != null) _SpaceCard(space: space),
          const _AddSpaceCard(),
        ],
      ),
    );
  }
}

/// A card standing off the page: a pale frame with a lit top edge, over
/// shadows that pull in as it is pressed.
class _RaisedCard extends StatefulWidget {
  const _RaisedCard({
    required this.label,
    required this.onTap,
    required this.child,
  });

  static const _radius = 26.0;
  static const _frame = 3.0;

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_RaisedCard> createState() => _RaisedCardState();
}

class _RaisedCardState extends State<_RaisedCard> {
  bool _pressed = false;

  void _press(bool value) => setState(() => _pressed = value);

  static BoxShadow _shadow(double alpha, double blur, double spread, double y) {
    return BoxShadow(
      // Warmed toward the brand, so it doesn't look like dirt on the sheet.
      color: const Color(0xFF2A0A1E).withValues(alpha: alpha),
      blurRadius: blur,
      spreadRadius: spread,
      offset: Offset(0, y),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(_RaisedCard._frame),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_RaisedCard._radius),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFFFFF), Color(0xFFE4DEE2)],
              ),
              boxShadow: _pressed
                  ? [_shadow(0.20, 4, 0, 1), _shadow(0.14, 12, -4, 6)]
                  : [
                      _shadow(0.16, 3, 0, 1),
                      _shadow(0.16, 12, -2, 6),
                      _shadow(0.32, 28, -7, 18),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                _RaisedCard._radius - _RaisedCard._frame,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

const _nameStyle = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w500,
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
);

/// A room's photo with its name at the top left.
class _SpaceCard extends StatelessWidget {
  const _SpaceCard({required this.space});

  final Space space;

  @override
  Widget build(BuildContext context) {
    return _RaisedCard(
      label: space.label,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SpaceDetailScreen(space: space),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            space.thumbnail!,
            package: 'godrej_one_sdk',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
          // Dark at the top to keep the name readable over a bright photo,
          // and at the foot to give the room some depth.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x80000000),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0x59000000),
                ],
                stops: [0, 0.45, 0.62, 1],
              ),
            ),
          ),
          Positioned(
            top: 14,
            left: 15,
            right: 10,
            // A long name shrinks to fit a narrow card.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                space.label,
                maxLines: 1,
                style: _nameStyle.copyWith(
                  color: Colors.white,
                  shadows: const [
                    Shadow(
                      color: Color(0x80000000),
                      blurRadius: 6,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddSpaceCard extends StatelessWidget {
  const _AddSpaceCard();

  @override
  Widget build(BuildContext context) {
    return _RaisedCard(
      label: 'Add Space',
      onTap: () => showElegantToast(context, 'More spaces coming soon'),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFBF9FA), Color(0xFFF0ECEE)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 14, 15, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Space', style: _nameStyle.copyWith(color: _brand)),
              const Spacer(),
              SvgPicture.asset(
                'images/svgs/spaces.svg',
                package: 'godrej_one_sdk',
                width: 32,
                height: 32,
                colorFilter: const ColorFilter.mode(_brand, BlendMode.srcIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
