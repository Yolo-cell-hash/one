import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_3d/home_3d.dart';
import 'package:home_3d/testing.dart';

import 'package:home_3d_example/main.dart';

void main() {
  testWidgets('a pin opens the device, and its switch shows in the house', (
    tester,
  ) async {
    Future<void> play() async {
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    await tester.pumpWidget(const ExampleApp());
    await play();
    final view = find.byType(Home3DView);
    final painter = tester
        .widget<CustomPaint>(
          find.descendant(of: view, matching: find.byType(CustomPaint)),
        )
        .painter!;
    final scene = (painter as HousePainter).scene;
    final door = scene.devices.firstWhere((d) => d.id == 'front_door');
    await tester.tapAt(
      tester.getTopLeft(view) + scene.pinOf(door, scene.projection)!.$1,
    );
    await play();
    expect(find.text('Locked'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await play();
    expect(find.text('Open'), findsOneWidget);
    expect(scene.looks['front_door']!.open, 1);
    await tester.tap(find.byTooltip('Close'));
    await play();
    expect(find.byType(Switch), findsNothing);
  });
}
