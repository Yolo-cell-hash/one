import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_3d/home_3d.dart';
import 'package:home_3d/testing.dart';

import 'house.dart';

void main() {
  Future<void> play(WidgetTester tester, [int ms = 1500]) async {
    for (var i = 0; i < ms ~/ 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  HouseScene sceneOf(WidgetTester tester) =>
      (tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(Home3DView),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as HousePainter)
          .scene;

  Offset floorOf(HouseScene scene, String id) {
    final at = scene.house.room(id)!.labelAt;
    return scene.projection.point(at.dx, at.dy, 0)!;
  }

  testWidgets('needs only a house', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Home3DView(house: testHouse)));
    await play(tester);
    // Taps nobody listens to do nothing.
    await tester.tapAt(floorOf(sceneOf(tester), 'hall'));
    await tester.tapAt(const Offset(2, 2));
    await play(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports taps on rooms, pins and beside the house', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Home3DView(
          house: testHouse,
          devices: testDevices,
          onRoom: (room) => taps.add(room.id),
          onDevice: (device) => taps.add(device.id),
          onOutside: () => taps.add('-'),
        ),
      ),
    );
    await play(tester);
    final scene = sceneOf(tester);
    await tester.tapAt(floorOf(scene, 'balcony'));
    final door = scene.devices.firstWhere((d) => d.id == 'door');
    await tester.tapAt(scene.pinOf(door, scene.projection)!.$1);
    await tester.tapAt(const Offset(2, 2));
    await play(tester);
    expect(taps, ['balcony', 'door', '-']);
  });

  testWidgets('a house made anew on every build keeps the camera', (
    tester,
  ) async {
    FloorPlan house(double width) => FloorPlan.fromRooms([
      RoomPlan.rect(
        id: 'a',
        name: 'A',
        left: 0,
        back: 0,
        width: width,
        depth: 4,
        color: 0xFFCDE7C6,
      ),
    ]);
    await tester.pumpWidget(MaterialApp(home: Home3DView(house: house(4))));
    await play(tester);
    await tester.drag(find.byType(Home3DView), const Offset(100, 0));
    await play(tester, 3000);
    final scene = sceneOf(tester);
    final turned = scene.pose;
    await tester.pumpWidget(MaterialApp(home: Home3DView(house: house(4))));
    await play(tester);
    expect(scene.pose.yaw, turned.yaw);
    expect(scene.pose.distance, turned.distance);
    // Another house is framed afresh.
    await tester.pumpWidget(MaterialApp(home: Home3DView(house: house(9))));
    await play(tester);
    expect(scene.pose.distance, greaterThan(turned.distance));
  });

  testWidgets('two houses side by side keep to themselves', (tester) async {
    FloorPlan one(List<Prism> Function() furniture) => FloorPlan.fromRooms([
      RoomPlan.rect(
        id: 'same',
        name: 'Same',
        left: 0,
        back: 0,
        width: 4,
        depth: 4,
        color: 0xFFCDE7C6,
        furniture: furniture,
      ),
    ]);
    var first = 0, second = 0;
    final a = one(() {
      first++;
      return plant(1, 1);
    });
    final b = one(() {
      second++;
      return chair(2, 2, Side.left);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            Expanded(child: Home3DView(house: a)),
            Expanded(child: Home3DView(house: b)),
          ],
        ),
      ),
    );
    await play(tester);
    // Each made its own furniture, once.
    expect((first, second), (1, 1));
  });

  testWidgets('a theme change shows', (tester) async {
    const green = Color(0xFF006644);
    await tester.pumpWidget(MaterialApp(home: Home3DView(house: testHouse)));
    await play(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Home3DView(
          house: testHouse,
          theme: const Home3DTheme(
            accent: green,
            pins: {PinTone.open: PinColors(fill: Color(0xFF123456))},
          ),
        ),
      ),
    );
    await play(tester);
    final theme = sceneOf(tester).theme;
    expect(theme.pin(PinTone.active).fill, green);
    expect(theme.pin(PinTone.idle).glyph, green);
    expect(theme.pin(PinTone.open).fill, const Color(0xFF123456));
  });
}
