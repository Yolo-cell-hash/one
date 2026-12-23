import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/screens/activity_trails_screen.dart';
import 'package:godrej_one_sdk/screens/customize_screen.dart';
import 'package:godrej_one_sdk/screens/devices_screen.dart';
import 'package:godrej_one_sdk/screens/home_screen.dart';
import 'package:godrej_one_sdk/screens/my_spaces_screen.dart';
import 'package:godrej_one_sdk/screens/account/profile_screen.dart';
import 'package:godrej_one_sdk/service/gia_chat.dart';
import 'package:godrej_one_sdk/widgets/glassy_container.dart';
import 'package:godrej_one_sdk/widgets/tab_navigator.dart';
import 'package:godrej_one_sdk/providers/bottom_bar_provider.dart';

/// Persistent chrome for the bottom-tab flow: the floating bottom bar is
/// built once, here, and stays in place while [IndexedStack] swaps which
/// tab's body is visible.
///
/// Which tab is selected lives in [BottomBarProvider], not local state —
/// tapping a bar icon calls `provider.select(i)`, so any other part of the
/// app can read or drive the active tab too. The bar's items are built
/// straight from `provider.items`, so there is exactly one list of
/// {id, icon, tooltip} in the app; nothing here can drift out of sync with
/// it.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    // In the order of [BottomBarProvider.defaultItems].
    _tabs = [
      const TabNavigator(tabId: 'home', root: HomeScreen()),
      const ActivityTrailsScreen(),
      const DevicesScreen(),
      const MySpacesScreen(),
      const ProfileScreen(),
      const TabNavigator(tabId: 'customize', root: CustomizeScreen()),
    ];
  }

  @override
  void dispose() {
    // The chat with Gia lasts while the resident is inside the home.
    GiaChat.shared.reset();
    super.dispose();
  }

  /// The bar shows five slots: the first four tabs, then a last slot that's
  /// Profile, or Customize while that's open. Tapping it opens Profile;
  /// long-pressing it opens Customize.
  static const _lastSlot = 4;

  BottomBarItem _toBarItem(
    BottomBarItemSpec spec,
    VoidCallback onTap, {
    VoidCallback? onLongPress,
  }) {
    final assetPath = spec.assetPath;
    // A tooltip would take the long press for itself.
    final tooltip = onLongPress == null ? spec.tooltip : null;
    return assetPath != null
        ? BottomBarItem.asset(
            spec.id,
            assetPath,
            tooltip: tooltip,
            onTap: onTap,
            onLongPress: onLongPress,
            longPressHint: onLongPress == null ? null : 'Customize',
            label: tooltip == null ? spec.tooltip : null,
          )
        : BottomBarItem.icon(
            spec.id,
            spec.icon!,
            tooltip: tooltip,
            onTap: onTap,
            onLongPress: onLongPress,
            longPressHint: onLongPress == null ? null : 'Customize',
            label: tooltip == null ? spec.tooltip : null,
          );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;

    final gutter = (w * 0.045).clamp(14.0, 24.0);
    final gap = (w * 0.035).clamp(12.0, 18.0);
    final barHeight = (w * 0.19).clamp(66.0, 84.0);

    final barProvider = context.watch<BottomBarProvider>();
    final index = barProvider.selectedIndex;
    final slots = [
      for (var i = 0; i < _lastSlot; i++) i,
      index > _lastSlot ? index : _lastSlot,
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(index: index, children: _tabs),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, gap * 0.5),
                child: GlassyContainer(
                  isABottomBar: true,
                  height: barHeight,
                  width: double.infinity,
                  // The default hairline is white-on-white and disappears
                  // over a white page — this dark, low-alpha border stays
                  // visible over that and over a room's photo.
                  borderExists: true,
                  borderColor: Colors.black.withValues(alpha: 0.06),
                  bottomBarSelectedIndex: slots.indexOf(index),
                  bottomBarItems: [
                    for (final i in slots.take(_lastSlot))
                      _toBarItem(
                        barProvider.items[i],
                        () => barProvider.select(i),
                      ),
                    _toBarItem(
                      barProvider.items[slots.last],
                      () => barProvider.select(_lastSlot),
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        barProvider.selectById('customize');
                      },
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
