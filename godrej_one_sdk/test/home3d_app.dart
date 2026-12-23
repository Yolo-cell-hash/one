import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/epadlock/padlock_links.dart';
import 'package:godrej_one_sdk/home3d/home_3d_view.dart';
import 'package:godrej_one_sdk/home3d/house_painter.dart';
import 'package:godrej_one_sdk/providers/bottom_bar_provider.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/screens/home_shell.dart';

/// The app's own font: text set in the test font is wider, and would not fit
/// where it does in the app.
Future<void> loadAppFont() async {
  final loader = FontLoader('packages/godrej_one_sdk/GEG');
  for (final weight in ['BodyCopy', 'Light', 'Bold']) {
    final bytes = File('fonts/GEG-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Drives the 3D home inside the whole app.
extension Home3DTester on WidgetTester {
  /// Lets [ms] milliseconds of animation play.
  Future<void> play(int ms) async {
    for (var i = 0; i < ms ~/ 20; i++) {
      await pump(const Duration(milliseconds: 20));
    }
  }

  /// Starts the app and opens the 3D home from Home's header.
  Future<(ProfileStore, DeviceStates)> openHome3D({
    Size size = const Size(390, 844),
    bool reduceMotion = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2
      ..padding = const FakeViewPadding(top: 72, bottom: 32)
      ..viewPadding = const FakeViewPadding(top: 72, bottom: 32);
    addTearDown(view.reset);
    if (reduceMotion) {
      platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(platformDispatcher.clearAllTestValues);
    }
    final store = ProfileStore();
    final states = DeviceStates();
    await pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => BottomBarProvider()),
          ChangeNotifierProvider(create: (_) => store),
          ChangeNotifierProvider(create: (_) => states),
          ChangeNotifierProvider(
            create: (_) => PadlockController(linkFor: padlockLinkFor),
          ),
        ],
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await play(300);
    await tap(find.bySemanticsLabel('3D view of your home'));
    await play(2200);
    expect(find.byType(Home3DView), findsOneWidget);
    return (store, states);
  }

  HouseScene get scene {
    final paint = widget<CustomPaint>(
      find.descendant(
        of: find.byType(Home3DView),
        matching: find.byType(CustomPaint),
      ),
    );
    return (paint.painter! as HousePainter).scene;
  }

  Offset _onScreen(Offset inView) =>
      getTopLeft(find.byType(Home3DView)) + inView;

  /// Where the pin of the device with this id is on screen.
  Offset pinAt(String id) => _onScreen(
    scene
        .pinOf(scene.devices.firstWhere((d) => d.id == id), scene.projection)!
        .$1,
  );

  Future<void> tapPin(String id) async {
    await tapAt(pinAt(id));
    await play(1200);
  }

  /// Taps the floor of a room where its name is.
  Future<void> tapRoom(String id) async {
    final (x, y) = scene.rooms.firstWhere((r) => r.plan.id == id).plan.label;
    await tapAt(_onScreen(scene.projection.point(x, y, 0)!));
    await play(1200);
  }

  Future<void> systemBack() async {
    await binding.handlePopRoute();
    await play(1000);
  }

  /// Takes the app down, and lets its last timers run out.
  Future<void> close() async {
    await pumpWidget(const SizedBox());
    await pump(const Duration(seconds: 10));
  }
}
