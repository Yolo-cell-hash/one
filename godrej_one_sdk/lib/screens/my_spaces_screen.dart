import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';
import 'package:godrej_one_sdk/widgets/soft_tile.dart';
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
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 13,
        // The room photos' own proportions.
        childAspectRatio: 684 / 464,
        padding: EdgeInsets.fromLTRB(
          17,
          18,
          17,
          barHeight + media.padding.bottom + gap * 2,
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

/// A room's photo with its name at the top left.
class _SpaceCard extends StatelessWidget {
  const _SpaceCard({required this.space});

  final Space space;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: space.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SpaceDetailScreen(space: space),
          ),
        ),
        child: SoftTileShadow(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SoftTile.radius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  space.thumbnail!,
                  package: 'godrej_one_sdk',
                  fit: BoxFit.cover,
                ),
                // Keeps the name readable over a bright photo.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [Color(0x66000000), Color(0x00000000)],
                    ),
                  ),
                ),
                Positioned(
                  top: 15,
                  left: 16,
                  right: 10,
                  child: Text(
                    space.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      color: Colors.white,
                      fontFamily: 'GEG',
                      package: 'godrej_one_sdk',
                    ),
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

class _AddSpaceCard extends StatelessWidget {
  const _AddSpaceCard();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Add Space',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => showElegantToast(context, 'More spaces coming soon'),
        child: SoftTile(
          height: null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Space',
                  style: TextStyle(
                    fontSize: 15.5,
                    color: _brand,
                    fontFamily: 'GEG',
                    package: 'godrej_one_sdk',
                  ),
                ),
                const Spacer(),
                SvgPicture.asset(
                  'images/svgs/spaces.svg',
                  package: 'godrej_one_sdk',
                  width: 26,
                  height: 26,
                  colorFilter: const ColorFilter.mode(_brand, BlendMode.srcIn),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
