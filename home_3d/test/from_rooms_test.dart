import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_3d/home_3d.dart';
import 'package:home_3d/testing.dart';

import 'house.dart';

RoomPlan _room(
  String id,
  double left,
  double back,
  double width,
  double depth, {
  bool isOutdoors = false,
}) => RoomPlan.rect(
  id: id,
  name: id,
  left: left,
  back: back,
  width: width,
  depth: depth,
  color: 0xFFCDE7C6,
  isOutdoors: isOutdoors,
);

Bounds _boundsOf(WallPlan w) {
  const t = WallPlan.thickness / 2;
  return w.isAcross
      ? Bounds(w.x0, w.y0 - t, 0, w.x1, w.y0 + t, 1)
      : Bounds(w.x0 - t, w.y0, 0, w.x0 + t, w.y1, 1);
}

/// How deep [a] and [b] go into each other, seen from above.
double _overlap(Bounds a, Bounds b) => math.min(
  math.min(a.maxX, b.maxX) - math.max(a.minX, b.minX),
  math.min(a.maxY, b.maxY) - math.max(a.minY, b.minY),
);

/// Every edge of every room has wall along all of it, no two walls overlap,
/// and none reaches into a room.
void _expectSound(FloorPlan house) {
  final walls = house.walls.map(_boundsOf).toList();
  for (var i = 0; i < walls.length; i++) {
    for (var j = i + 1; j < walls.length; j++) {
      expect(_overlap(walls[i], walls[j]), lessThan(1e-6), reason: '$i, $j');
    }
    for (final room in house.rooms) {
      expect(_overlap(walls[i], room.floor), lessThan(1e-6), reason: room.id);
    }
  }
  bool walled(double x, double y) => walls.any(
    (b) =>
        x > b.minX - 1e-6 &&
        x < b.maxX + 1e-6 &&
        y > b.minY - 1e-6 &&
        y < b.maxY + 1e-6,
  );
  const t = WallPlan.thickness / 2;
  for (final RoomPlan(floor: f, :id) in house.rooms) {
    for (var i = 0; i <= 100; i++) {
      // From corner to corner, the corners themselves included.
      final x = f.minX - t + (f.maxX - f.minX + 2 * t) * i / 100;
      final y = f.minY - t + (f.maxY - f.minY + 2 * t) * i / 100;
      for (final (px, py) in [
        (x, f.minY - t),
        (x, f.maxY + t),
        (f.minX - t, y),
        (f.maxX + t, y),
      ]) {
        expect(walled(px, py), isTrue, reason: '$id at $px, $py');
      }
    }
  }
  for (final wall in house.walls) {
    final start = wall.isAcross ? wall.x0 : wall.y0;
    final end = wall.isAcross ? wall.x1 : wall.y1;
    for (final gap in wall.openings) {
      expect(gap.from, greaterThan(start));
      expect(gap.to, lessThan(end));
    }
  }
}

void main() {
  test('walls follow from the rooms', () {
    _expectSound(testHouse);
    expect((testHouse.width, testHouse.depth), (9, 8));
    WallPlan between(String? a, String? b) => testHouse.walls.firstWhere(
      (w) => {w.before, w.after}.containsAll({a, b}),
    );
    expect(between('living', 'hall').kind, WallKind.inner);
    expect(between('living', null).kind, WallKind.outer);
    expect(between('balcony', null).kind, WallKind.railing);
    expect(between('living', 'hall').openings.single.isWindow, isFalse);
    expect(between('living', 'bedroom').openings, isEmpty);
  });

  test('whatever shape the house is', () {
    // Rooms cut out of a grid at random, some places left empty.
    final random = math.Random(3);
    for (var n = 0; n < 200; n++) {
      final xs = [0.0], ys = [0.0];
      for (var i = 0; i < 4; i++) {
        xs.add(xs.last + 1.1 + random.nextInt(30) / 10);
        ys.add(ys.last + 1.1 + random.nextInt(30) / 10);
      }
      final taken = <(int, int)>{};
      final rooms = <RoomPlan>[];
      for (var c = 0; c < 4; c++) {
        for (var r = 0; r < 4; r++) {
          if (taken.contains((c, r)) || random.nextInt(5) == 0) continue;
          final wide = c < 3 && random.nextBool() && !taken.contains((c + 1, r))
              ? 2
              : 1;
          final deep =
              r < 3 &&
                  random.nextBool() &&
                  [
                    for (var i = 0; i < wide; i++) (c + i, r + 1),
                  ].every((cell) => !taken.contains(cell))
              ? 2
              : 1;
          for (var i = 0; i < wide; i++) {
            for (var j = 0; j < deep; j++) {
              taken.add((c + i, r + j));
            }
          }
          rooms.add(
            _room(
              '$c$r',
              xs[c],
              ys[r],
              xs[c + wide] - xs[c],
              ys[r + deep] - ys[r],
              isOutdoors: random.nextInt(6) == 0,
            ),
          );
        }
      }
      _expectSound(FloorPlan.fromRooms(rooms));
    }
  });

  test('an entrance is in the outer wall, and its lock is on the door', () {
    for (final side in Side.values) {
      final house = FloorPlan.fromRooms(
        [_room('only', 0, 0, 4, 5)],
        entrances: [EntranceDoor(room: 'only', side: side, lockId: 'lock')],
      );
      _expectSound(house);
      final door = house.doors.single;
      expect(door.outside, side);
      expect(
        house.walls.expand((w) => w.openings).where((o) => !o.isWindow),
        hasLength(1),
      );
      final lock = placeDevices(house, [
        const HouseDevice(
          id: 'lock',
          room: 'only',
          label: 'Lock',
          icon: IconData(0),
        ),
      ]).single.spot!;
      expect(lock.model, DeviceModel.doorLock);
      expect(lock.faces, side);
      expect((lock.x - 2) * side.dx + (lock.y - 2.5) * side.dy, greaterThan(1));
    }
  });

  test('says what is wrong with a door that has no wall', () {
    final rooms = [_room('a', 0, 0, 3, 3), _room('b', 4, 0, 3, 3)];
    expect(
      () => FloorPlan.fromRooms(rooms, doorways: [('a', 'b')]),
      throwsArgumentError,
    );
    expect(
      () => FloorPlan.fromRooms(
        [_room('a', 0, 0, 3, 3), _room('b', 3, 0, 3, 3)],
        entrances: [const EntranceDoor(room: 'a', side: Side.right)],
      ),
      throwsArgumentError,
    );
  });
}
