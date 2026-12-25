import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/epadlock/padlock_links.dart';
import 'package:godrej_one_sdk/models/space.dart';
import 'package:godrej_one_sdk/models/trail_device.dart';
import 'package:godrej_one_sdk/providers/bottom_bar_provider.dart';
import 'package:godrej_one_sdk/providers/device_states.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/screens/cameras_screen.dart';
import 'package:godrej_one_sdk/screens/home_screen.dart';
import 'package:godrej_one_sdk/screens/home_shell.dart';
import 'package:godrej_one_sdk/screens/landing_page.dart';
import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/service/account_devices.dart';
import 'package:godrej_one_sdk/widgets/camera_layout.dart';
import 'package:godrej_one_sdk/widgets/device_control_panel.dart';
import 'package:godrej_one_sdk/widgets/doorbell_picture.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';

import 'home3d_app.dart';

extension on WidgetTester {
  Future<ProfileStore> start(Widget home) async {
    SharedPreferences.setMockInitialValues({});
    view
      ..physicalSize = const Size(390, 844) * 2
      ..devicePixelRatio = 2
      ..padding = const FakeViewPadding(top: 72, bottom: 32)
      ..viewPadding = const FakeViewPadding(top: 72, bottom: 32);
    addTearDown(view.reset);
    final store = ProfileStore();
    await pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => BottomBarProvider()),
          ChangeNotifierProvider(create: (_) => store),
          ChangeNotifierProvider(create: (_) => DeviceStates()),
          ChangeNotifierProvider(
            create: (_) => PadlockController(linkFor: padlockLinkFor),
          ),
        ],
        child: MaterialApp(home: home),
      ),
    );
    await play(400);
    return store;
  }

  /// What tapping the device in the Devices list does.
  Future<void> openDevice(String id) async {
    openDevicePage(
      element(find.byType(HomeScreen, skipOffstage: false)),
      demoTrailDevices.firstWhere((d) => d.id == id),
    );
    await play(700);
  }

  Finder inHeader(String text) =>
      find.descendant(of: find.byType(DeviceHeader), matching: find.text(text));

  /// The tiles' titles as rows, top to bottom, checking that every tile is
  /// the same size and each row is level.
  List<(String, String)> rowsOf(List<String> titles) {
    final rects = {
      for (final title in titles) title: getRect(find.bySemanticsLabel(title)),
    };
    expect(rects.values.map((r) => r.size).toSet(), hasLength(1));
    final sorted = [...titles]
      ..sort((a, b) {
        final byRow = rects[a]!.top.compareTo(rects[b]!.top);
        return byRow != 0 ? byRow : rects[a]!.left.compareTo(rects[b]!.left);
      });
    for (var i = 0; i < sorted.length; i += 2) {
      expect(rects[sorted[i]]!.top, rects[sorted[i + 1]]!.top);
    }
    return [
      for (var i = 0; i < sorted.length; i += 2) (sorted[i], sorted[i + 1]),
    ];
  }
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('the landing camera button opens all the cameras', (
    tester,
  ) async {
    await tester.start(const LandingPage());
    await tester.tap(find.bySemanticsLabel('Cameras'));
    await tester.play(1000);
    expect(find.byType(CamerasScreen), findsOneWidget);
    expect(find.byType(CameraFeed), findsNWidgets(4));
    expect(tester.inHeader('Connected Camera'), findsOneWidget);
    // Back goes through Home, as it does from Profile.
    await tester.systemBack();
    expect(find.byType(CamerasScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.systemBack();
    expect(find.byType(HomeShell), findsNothing);
    expect(find.byType(LandingPage), findsOneWidget);
    // Going in the usual way afterwards starts on Home itself.
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.play(4800);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CamerasScreen), findsNothing);
    await tester.close();
  });

  testWidgets('the landing door phone button opens its page', (tester) async {
    await tester.start(const LandingPage());
    await tester.tap(find.bySemanticsLabel('Video Door Phone'));
    await tester.play(1000);
    expect(find.byType(DoorbellPicture), findsOneWidget);
    expect(tester.inHeader('Video Door Phone'), findsOneWidget);
    await tester.systemBack();
    expect(find.byType(DoorbellPicture), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.systemBack();
    expect(find.byType(LandingPage), findsOneWidget);
    await tester.close();
  });

  testWidgets('the door phone has its picture over its tiles', (tester) async {
    final store = await tester.start(const HomeShell());
    // Home's card keeps the short name.
    expect(find.text('VDP'), findsOneWidget);
    await tester.openDevice('vdb');
    expect(tester.inHeader('Video Door Phone'), findsOneWidget);
    expect(tester.inHeader('Entrance'), findsOneWidget);
    expect(find.bySemanticsLabel('Change photo'), findsNothing);
    expect(
      tester.rowsOf([
        'Activity Trail',
        'Manage User',
        'Capture when ringing',
        '2 way talk',
      ]),
      [
        ('2 way talk', 'Capture when ringing'),
        ('Manage User', 'Activity Trail'),
      ],
    );
    expect(
      tester.getRect(find.byType(DoorbellPicture)).bottom,
      lessThan(tester.getRect(find.bySemanticsLabel('2 way talk')).top),
    );
    await tester.tap(find.bySemanticsLabel('Capture'));
    await tester.play(400);
    expect(find.text('Capture coming soon'), findsOneWidget);
    store.renameDevice('vdb', 'Front bell');
    await tester.play(400);
    expect(tester.inHeader('Front bell'), findsOneWidget);
    await tester.close();
  });

  testWidgets('a camera from the devices list opens alone', (tester) async {
    await tester.start(const HomeShell());
    for (final (id, name, place) in [
      ('eve_bullet', 'Eve Pro 4G Bullet', 'Entrance'),
      ('eve_mini_pt', 'Eve Pro 4G Mini-PT', 'Back door'),
    ]) {
      await tester.openDevice(id);
      expect(find.byType(CameraFeed), findsOneWidget);
      expect(tester.inHeader(name), findsOneWidget);
      expect(tester.inHeader(place), findsOneWidget);
      expect(
        tester.rowsOf([
          'Activity Trail',
          'Manage User',
          'SOS',
          'Speak',
          'Record',
          'Capture',
        ]),
        [
          ('Capture', 'Record'),
          ('Speak', 'SOS'),
          ('Manage User', 'Activity Trail'),
        ],
      );
      await tester.systemBack();
      expect(find.byType(HomeScreen), findsOneWidget);
    }
    await tester.close();
  });

  testWidgets('a lock\'s page has its name, its tiles and who has access', (
    tester,
  ) async {
    await tester.start(const HomeShell());
    for (final (id, name, first, second, hint) in [
      ('iot9', 'IoT 9', 'Device Vitals', 'Gateway', ' the main door'),
      ('gsl_d1', 'GSL D1', 'Battery : 10%', 'Bluetooth', ' the back door'),
      ('astron', 'Astron', 'Device Vitals', 'Passage Mode', ''),
      ('nx_pro', 'NX Pro', 'Generate OTP', 'Battery : 76%', null),
    ]) {
      await tester.openDevice(id);
      expect(tester.inHeader(name), findsOneWidget, reason: id);
      expect(find.textContaining('Hey '), findsNothing, reason: id);
      expect(tester.rowsOf(['Activity Trail', 'Manage User', second, first]), [
        (first, second),
        ('Manage User', 'Activity Trail'),
      ]);
      // The locker opens with an OTP, not from here.
      expect(
        find.byType(DeviceLockButton),
        hint == null ? findsNothing : findsOneWidget,
      );
      if (hint != null) {
        expect(find.text('Press and hold to unlock$hint'), findsOneWidget);
      }
      await tester.systemBack();
    }
    await tester.close();
  });

  testWidgets('the header follows a new name', (tester) async {
    final store = await tester.start(const HomeShell());
    store.renameDevice('astron', 'Shoe cupboard');
    await tester.openDevice('astron');
    expect(tester.inHeader('Shoe cupboard'), findsOneWidget);
    expect(tester.inHeader('Master bedroom'), findsOneWidget);
    await tester.close();
  });

  testWidgets('Astron is online and Rion is offline', (tester) async {
    await tester.start(const HomeShell());
    await tester.openDevice('rion');
    expect(find.text('Rion is offline'), findsOneWidget);
    expect(find.byType(SpaceDetailScreen), findsNothing);
    await tester.play(2500);
    await tester.openDevice('astron');
    expect(find.byType(SpaceDetailScreen), findsOneWidget);
    await tester.close();
  });

  testWidgets('from its room, a device opens its page and back closes it', (
    tester,
  ) async {
    final entrance = demoSpaces.firstWhere((s) => s.id == 'entrance');
    await tester.start(SpaceDetailScreen(space: entrance));
    expect(find.text('Your space'), findsOneWidget);
    await tester.tap(find.text('IoT 9'));
    await tester.play(700);
    expect(find.text('Your space'), findsNothing);
    expect(tester.inHeader('IoT 9'), findsOneWidget);
    await tester.systemBack();
    expect(find.text('Your space'), findsOneWidget);
    expect(find.byType(DeviceHeader), findsNothing);
    await tester.close();
  });
}
