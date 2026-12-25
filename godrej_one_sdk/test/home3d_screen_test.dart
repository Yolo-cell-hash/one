import 'package:flutter_test/flutter_test.dart';
import 'package:home_3d/home_3d.dart';
import 'package:home_3d/testing.dart';

import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/widgets/device_control_panel.dart';
import 'package:godrej_one_sdk/widgets/doorbell_picture.dart';
import 'package:godrej_one_sdk/widgets/home_3d_panels.dart';
import 'package:godrej_one_sdk/widgets/space_toggle.dart';

import 'home3d_app.dart';

const _door = 'entrance/Main Door Lock';
const _lamp = 'living_room/Ceiling Lights';

void main() {
  setUpAll(loadAppFont);

  testWidgets('house, room, device, page, and back at each step', (
    tester,
  ) async {
    await tester.openHome3D();
    expect(find.byType(HousePanel), findsNothing);

    await tester.tapRoom('living_room');
    expect(find.byType(HouseRoomPanel), findsOneWidget);
    expect(tester.scene.focusOf('living_room'), 1);
    expect(tester.scene.focusOf('kitchen'), 0);

    await tester.tapPin(_lamp);
    expect(find.byType(HouseDeviceCard), findsOneWidget);

    await tester.tap(find.text('Open device'));
    await tester.play(800);
    expect(find.byType(SpaceDetailScreen), findsOneWidget);
    expect(find.byType(DeviceControlPanel), findsOneWidget);

    await tester.systemBack();
    expect(find.byType(SpaceDetailScreen), findsNothing);
    expect(find.byType(HouseDeviceCard), findsOneWidget);
    await tester.systemBack();
    expect(find.byType(HouseDeviceCard), findsNothing);
    expect(find.byType(HouseRoomPanel), findsOneWidget);
    await tester.systemBack();
    expect(find.byType(HousePanel), findsNothing);
    expect(find.byType(Home3DView), findsOneWidget);
    expect(tester.scene.anyFocus, 0);
    await tester.systemBack();
    expect(find.byType(Home3DView), findsNothing);
    await tester.close();
  });

  testWidgets('"Open space" opens the room, the header button goes home', (
    tester,
  ) async {
    await tester.openHome3D();
    await tester.tapRoom('kitchen');
    await tester.tap(find.text('Open space'));
    await tester.play(800);
    final page = tester.widget<SpaceDetailScreen>(
      find.byType(SpaceDetailScreen),
    );
    expect(page.space.id, 'kitchen');
    await tester.systemBack();
    await tester.tap(find.bySemanticsLabel('Back to your devices'));
    await tester.play(800);
    expect(find.byType(Home3DView), findsNothing);
    await tester.close();
  });

  testWidgets('a switch in the house and on the page are the same one', (
    tester,
  ) async {
    final (_, states) = await tester.openHome3D();
    await tester.tapPin(_lamp);
    await tester.tap(find.byType(SpaceToggle));
    await tester.play(600);
    expect(states.isOn(_lamp), isFalse);
    expect(tester.scene.looks[_lamp]!.level, 0);

    await tester.tap(find.text('Open device'));
    await tester.play(800);
    expect(find.text('Ceiling Lights · Off'), findsOneWidget);
    await tester.tap(find.text('Ceiling Lights · Off'));
    await tester.play(300);
    expect(find.text('Ceiling Lights · On'), findsOneWidget);

    await tester.systemBack();
    expect(find.byType(HouseDeviceCard), findsOneWidget);
    expect(states.isOn(_lamp), isTrue);
    expect(tester.scene.looks[_lamp]!.level, greaterThan(0.5));
    await tester.close();
  });

  testWidgets('a room\'s master switch leaves the fridge on', (tester) async {
    final (_, states) = await tester.openHome3D();
    await tester.tapRoom('kitchen');
    await tester.tap(find.byType(SpaceToggle));
    await tester.play(600);
    expect(states.isOn('kitchen/Chimney'), isFalse);
    expect(states.isOn('kitchen/Refrigerator'), isTrue);
    expect(tester.scene.looks['kitchen/Chimney']!.on, 0);
    await tester.close();
  });

  testWidgets('tapping never unlocks; holding does, until it locks itself', (
    tester,
  ) async {
    final (_, states) = await tester.openHome3D();
    await tester.tapPin(_door);
    expect(states.isUnlocked(_door), isFalse);
    final button = find.byType(DeviceLockButton);
    final middle =
        tester.getTopLeft(button) +
        Offset(tester.getSize(button).width / 2, 46);
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(middle);
      await tester.play(120);
    }
    expect(states.isUnlocked(_door), isFalse);

    final hold = await tester.startGesture(middle);
    await tester.play(1500);
    await hold.up();
    expect(states.isUnlocked(_door), isTrue);
    await tester.play(1000);
    expect(tester.scene.looks[_door]!.open, greaterThan(0.9));
    expect(find.text('1 unlocked'), findsOneWidget);

    // It locks itself with the house out of sight, too.
    await tester.systemBack();
    await tester.systemBack();
    await tester.systemBack();
    expect(find.byType(Home3DView), findsNothing);
    expect(states.isUnlocked(_door), isTrue);
    await tester.play(6000);
    expect(states.isUnlocked(_door), isFalse);
    await tester.close();
  });

  testWidgets('an offline device says so', (tester) async {
    await tester.openHome3D();
    await tester.tapPin('kids_bedroom/Rion');
    expect(find.text('Rion is offline'), findsOneWidget);
    expect(find.byType(HousePanel), findsNothing);
    await tester.close();
  });

  testWidgets('the door phone shows its picture and opens its page', (
    tester,
  ) async {
    await tester.openHome3D();
    await tester.tapPin('entrance/VDP');
    expect(find.text('Main door · Live'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Live picture. Opens the device'));
    await tester.play(900);
    expect(find.byType(DoorbellPicture), findsOneWidget);
    await tester.close();
  });

  testWidgets('renamed devices show their name, removed ones are gone', (
    tester,
  ) async {
    final (store, _) = await tester.openHome3D();
    store
      ..renameDevice('nx_pro', 'Jewellery safe')
      ..removeDevice('gsl_d1');
    await tester.play(400);
    expect(
      tester.scene.devices.map((d) => d.id),
      isNot(contains('back_door/GSL D1')),
    );
    expect(find.text('2 alerts'), findsOneWidget);
    await tester.tapPin('master_bedroom/NX Pro');
    expect(find.text('Jewellery safe'), findsOneWidget);
    // Removed while its card is open: back to its room.
    store.removeDevice('nx_pro');
    await tester.play(900);
    expect(find.byType(HouseDeviceCard), findsNothing);
    expect(find.byType(HouseRoomPanel), findsOneWidget);
    await tester.close();
  });

  testWidgets('chips point out what they are about', (tester) async {
    final (_, states) = await tester.openHome3D();
    double shown(String id) => tester.scene.pins[id]!;
    await tester.tap(find.text('3 alerts'));
    await tester.play(900);
    expect(shown(_door), greaterThan(1));
    expect(shown(_lamp), lessThan(0.5));
    await tester.tap(find.text('3 alerts'));
    await tester.play(900);
    expect(shown(_lamp), 1);

    states
      ..setOn(_lamp, false)
      ..setOn('balcony/Garden Lights', false);
    await tester.play(300);
    await tester.tap(find.text('3 lights on'));
    await tester.play(900);
    expect(shown('entrance/Foyer Lights'), greaterThan(1));
    expect(shown(_lamp), lessThan(0.5));
    await tester.systemBack();
    expect(shown(_lamp), 1);
    expect(find.byType(Home3DView), findsOneWidget);
    await tester.close();
  });

  testWidgets('turning, zooming, the flat plan and reset', (tester) async {
    await tester.openHome3D();
    final HouseScene scene = tester.scene;
    final start = scene.pose;
    await tester.drag(find.byType(Home3DView), const Offset(120, 0));
    await tester.play(200);
    expect(scene.pose.yaw, greaterThan(start.yaw + 0.5));
    // However hard it's pulled, it doesn't flip over.
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(Home3DView), const Offset(0, 300));
    }
    await tester.play(200);
    expect(scene.pose.pitch, lessThan(1.3));

    final middle = tester.getCenter(find.byType(Home3DView));
    final a = await tester.startGesture(middle - const Offset(40, 0));
    final b = await tester.startGesture(middle + const Offset(40, 0));
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(-8, 0));
      await b.moveBy(const Offset(8, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await tester.play(200);
    expect(scene.pose.distance, lessThan(start.distance * 0.6));

    await tester.tap(find.byTooltip('Show as a flat plan'));
    await tester.play(1000);
    expect(scene.pose.pitch, closeTo(1.5708, 0.001));
    expect(scene.pose.yaw % 6.2832, closeTo(0, 0.001));
    await tester.tapRoom('dining');
    expect(find.byType(HouseRoomPanel), findsOneWidget);
    await tester.tap(find.byTooltip('Show in 3D'));
    await tester.play(1000);
    await tester.tap(find.byTooltip('Reset the view'));
    await tester.play(1500);
    expect(find.byType(HousePanel), findsNothing);
    expect(scene.pose.yaw, closeTo(start.yaw, 0.001));
    expect(scene.pose.pitch, closeTo(start.pitch, 0.001));
    expect(scene.pose.distance, closeTo(start.distance, 0.01));
    await tester.close();
  });

  testWidgets('a house at rest draws no frames', (tester) async {
    await tester.openHome3D();
    var drawn = 0;
    void count() => drawn++;
    tester.scene.addListener(count);
    await tester.play(1000);
    expect(drawn, 0);
    await tester.tapRoom('balcony');
    expect(drawn, greaterThan(20));
    drawn = 0;
    await tester.play(1000);
    expect(drawn, 0);
    tester.scene.removeListener(count);
    await tester.close();
  });

  testWidgets('with reduced motion it is there at once', (tester) async {
    await tester.openHome3D(reduceMotion: true);
    final before = tester.scene.pose;
    final Offset(dx: x, dy: y) = tester.scene.rooms.first.labelAt;
    final at = tester.scene.projection.point(x, y, 0)!;
    await tester.tapAt(tester.getTopLeft(find.byType(Home3DView)) + at);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    final after = tester.scene.pose;
    expect(after.distance, lessThan(before.distance));
    await tester.play(800);
    expect(tester.scene.pose.distance, after.distance);
    expect(tester.scene.focusOf(tester.scene.rooms.first.id), 1);
    await tester.close();
  });

  testWidgets('rooms and devices are there for a screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.openHome3D();
    for (final label in [
      'Master bedroom',
      'Kitchen',
      'IoT 9, Locked',
      'Smart TV, On',
      'Astron, Locked',
      'Rion, Offline',
    ]) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    tester.semantics.tap(find.semantics.byLabel('Kitchen'));
    await tester.play(1500);
    expect(find.byType(HouseRoomPanel), findsOneWidget);
    semantics.dispose();
    await tester.close();
  });
}
