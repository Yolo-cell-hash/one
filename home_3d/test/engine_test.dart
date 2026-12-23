import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_3d/home_3d.dart';
import 'package:home_3d/testing.dart';

import 'house.dart';

const _size = Size(390, 640);

/// Cameras all around the house, near and far, and straight above.
Iterable<CameraPose> get _poses sync* {
  final random = math.Random(7);
  for (var i = 0; i < 60; i++) {
    yield CameraPose(
      yaw: random.nextDouble() * 2 * math.pi,
      pitch: 0.5 + random.nextDouble() * 0.75,
      distance: 12 + random.nextDouble() * 30,
      target: Point3(random.nextDouble() * 12, random.nextDouble() * 9, 0.5),
      shift: Offset(0, random.nextDouble() * -80),
    );
  }
  yield const CameraPose(
    yaw: 0,
    pitch: CameraPose.straightDown,
    distance: 32,
    target: Point3(6, 4.5, 0),
  );
}

void _expectInside(Bounds inner, Bounds outer, String what) {
  const slack = 1e-6;
  expect(inner.minX, greaterThanOrEqualTo(outer.minX - slack), reason: what);
  expect(inner.minY, greaterThanOrEqualTo(outer.minY - slack), reason: what);
  expect(inner.minZ, greaterThanOrEqualTo(-slack), reason: what);
  expect(inner.maxX, lessThanOrEqualTo(outer.maxX + slack), reason: what);
  expect(inner.maxY, lessThanOrEqualTo(outer.maxY + slack), reason: what);
}

void main() {
  group('places', () {
    test('devices without a place line up inside the room', () {
      for (final room in testHouse.rooms) {
        final spots = [for (var i = 0; i < 6; i++) room.spareSpot(i)];
        for (final spot in spots) {
          for (final part in modelOf(spot, const DeviceLook())) {
            _expectInside(part.bounds, room.floor, room.id);
          }
        }
        expect({for (final s in spots) (s.x, s.y)}, hasLength(6));
      }
    });
  });

  group('camera', () {
    test('the floor under a finger is the floor drawn there', () {
      for (final pose in _poses) {
        final view = Projection(pose, _size);
        for (var x = 0.5; x < 12; x += 2.3) {
          for (var y = 0.5; y < 9; y += 2.1) {
            final at = view.point(x, y, 0);
            if (at == null) continue;
            final floor = view.floorAt(at)!;
            expect(floor.dx, closeTo(x, 1e-6));
            expect(floor.dy, closeTo(y, 1e-6));
          }
        }
      }
    });

    test('framing shows the whole box in the area, and fills it', () {
      const area = Rect.fromLTRB(6, 60, 384, 420);
      for (final yaw in [0.0, 0.8, 2.4, 4.0]) {
        for (final pitch in [0.6, 1.0, CameraPose.straightDown]) {
          for (final box in [
            testHouse.bounds,
            for (final room in testHouse.rooms) room.floor,
          ]) {
            final view = Projection(
              CameraPose.framing(
                box,
                yaw: yaw,
                pitch: pitch,
                size: _size,
                area: area,
              ),
              _size,
            );
            Rect? seen;
            for (final x in [box.minX, box.maxX]) {
              for (final y in [box.minY, box.maxY]) {
                for (final z in [box.minZ, box.maxZ]) {
                  final at = Rect.fromCircle(
                    center: view.point(x, y, z)!,
                    radius: 0,
                  );
                  seen = seen?.expandToInclude(at) ?? at;
                }
              }
            }
            expect(area.inflate(0.5).expandToInclude(seen!), area.inflate(0.5));
            expect(
              math.max(seen.width / area.width, seen.height / area.height),
              closeTo(1, 0.01),
            );
          }
        }
      }
    });

    test('flights turn the short way round', () {
      const from = CameraPose(
        yaw: 0.2,
        pitch: 1,
        distance: 10,
        target: Point3(0, 0, 0),
      );
      final to = from.copyWith(yaw: 2 * math.pi - 0.2, distance: 40);
      final half = CameraPose.lerp(from, to, 0.5);
      expect(half.yaw, closeTo(0, 1e-9));
      expect(half.distance, closeTo(20, 1e-9));
    });
  });

  group('drawing order', () {
    void check(List<Bounds> boxes, String what) {
      for (final pose in _poses) {
        final eye = Projection(pose, _size).eye;
        final order = backToFront(boxes, eye);
        expect(order.toSet(), hasLength(boxes.length));
        final place = List.filled(boxes.length, 0);
        for (final (i, box) in order.indexed) {
          place[box] = i;
        }
        for (var a = 0; a < boxes.length; a++) {
          for (var b = 0; b < boxes.length; b++) {
            if (a == b || !mayHide(boxes[a], boxes[b], eye)) continue;
            if (mayHide(boxes[b], boxes[a], eye)) continue;
            expect(place[a], greaterThan(place[b]), reason: '$what: $a, $b');
          }
        }
      }
    }

    /// What stands in [room], as it's drawn.
    List<Bounds> standingIn(RoomPlan room, DeviceLook look) => [
      for (final part in room.furniture())
        if (!part.isFlat) part.bounds,
      for (final spot in room.spots.values)
        for (final part in modelOf(spot, look)) part.bounds,
    ];
    const looks = [
      DeviceLook(),
      DeviceLook(on: 0, level: 0),
      DeviceLook(open: 1),
    ];

    test('no two things take up the same space', () {
      double shared(double aMin, double aMax, double bMin, double bMax) =>
          math.min(aMax, bMax) - math.max(aMin, bMin);
      for (final room in testHouse.rooms) {
        for (final look in looks) {
          final boxes = standingIn(room, look);
          for (var i = 0; i < boxes.length; i++) {
            for (final b in boxes.skip(i + 1)) {
              final a = boxes[i];
              expect(
                [
                  shared(a.minX, a.maxX, b.minX, b.maxX),
                  shared(a.minY, a.maxY, b.minY, b.maxY),
                  shared(a.minZ, a.maxZ, b.minZ, b.maxZ),
                ].reduce(math.min),
                lessThan(1e-3),
                reason: '${room.id}: $i',
              );
            }
          }
        }
      }
    });

    test('nothing in a room is painted over by what is behind it', () {
      for (final room in testHouse.rooms) {
        for (final look in looks) {
          check(standingIn(room, look), room.id);
        }
      }
    });

    test('nor is a room by the one behind it', () {
      check([for (final room in testHouse.rooms) room.floor], 'rooms');
    });
  });

  group('tapping', () {
    HouseScene sceneAt(CameraPose pose) => HouseScene()
      ..size = _size
      ..pose = pose
      ..house = testHouse
      ..devices = placeDevices(testHouse, testDevices);

    test('finds the room under the finger', () {
      for (final pose in _poses) {
        final scene = sceneAt(pose);
        for (final room in testHouse.rooms) {
          final f = room.floor;
          final at = scene.projection.point(
            (f.minX + f.maxX) / 2,
            (f.minY + f.maxY) / 2,
            0,
          );
          if (at != null) expect(scene.roomAt(at)?.id, room.id);
        }
        expect(scene.roomAt(const Offset(-90000, 90000)), isNull);
      }
    });

    test('finds the pin under the finger, the nearest where they crowd', () {
      for (final pose in _poses) {
        final scene = sceneAt(pose);
        final view = scene.projection;
        final pins = {
          for (final d in scene.devices)
            if (scene.pinOf(d, view) case (final centre, _)) d.id: centre,
        };
        for (final MapEntry(key: id, value: at) in pins.entries) {
          final found = scene.deviceAt(at)!;
          expect((pins[found.id]! - at).distance, lessThan(1e-6), reason: id);
        }
      }
    });

    test('a room\'s name is the room, unless a pin covers it', () {
      for (final pose in _poses) {
        final scene = sceneAt(pose);
        final view = scene.projection;
        for (final plan in testHouse.rooms) {
          final at = view.point(plan.labelAt.dx, plan.labelAt.dy, 0);
          if (at == null) continue;
          expect(scene.roomAt(at)?.id, plan.id);
          if (scene.deviceAt(at) case final device?) {
            final (centre, r) = scene.pinOf(device, view)!;
            expect((centre - at).distance, lessThan(r + 1), reason: plan.id);
          }
        }
      }
    });

    test('ignores pins that are out of the way', () {
      final scene = sceneAt(_poses.first);
      final device = scene.devices.first;
      final (at, _) = scene.pinOf(device, scene.projection)!;
      for (final d in scene.devices) {
        scene.pins[d.id] = 0;
      }
      expect(scene.deviceAt(at), isNull);
    });
  });
}
