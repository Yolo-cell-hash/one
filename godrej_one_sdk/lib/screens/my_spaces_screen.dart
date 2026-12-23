import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/models/photo.dart';
import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/bar_metrics.dart';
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
    final barHeight = homeBarHeight(w);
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
          for (final space in listedSpaces) _SpaceCard(space: space),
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
    final photo =
        context.select<ProfileStore, String?>(
          (store) => store.spacePhoto(space.id),
        ) ??
        space.thumbnail!;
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
                Image(
                  // A picked photo can be far larger than the card.
                  image: ResizeImage.resizeIfNeeded(
                    800,
                    null,
                    photoImage(photo),
                  ),
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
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
                  // A long name shrinks to fit a narrow card.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      space.label,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        fontFamily: 'GEG',
                        package: 'godrej_one_sdk',
                      ),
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
                    fontSize: 18,
                    color: _brand,
                    fontFamily: 'GEG',
                    package: 'godrej_one_sdk',
                  ),
                ),
                const Spacer(),
                SvgPicture.asset(
                  'images/svgs/spaces.svg',
                  package: 'godrej_one_sdk',
                  width: 30,
                  height: 30,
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
