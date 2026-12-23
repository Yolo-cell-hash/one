import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'package:godrej_one_sdk/home3d/camera.dart';
import 'package:godrej_one_sdk/home3d/device_models.dart';
import 'package:godrej_one_sdk/home3d/floor_plan.dart';
import 'package:godrej_one_sdk/home3d/mesh.dart';

/// How a device's pin looks.
enum PinTone {
  /// On, armed or locked: the brand colour.
  active(0xFF810055, 0xFFFFFFFF, 0xFFFFFFFF),

  /// Switched off: white.
  idle(0xFFFFFFFF, 0xFF810055, 0xFFB98AA8),

  /// An open lock: green.
  open(0xFF2FA82F, 0xFFFFFFFF, 0xFFFFFFFF),

  /// Needs attention, e.g. a low battery: amber.
  warning(0xFFE99A07, 0xFFFFFFFF, 0xFFFFFFFF),

  /// Can't be reached, or not supported yet: grey.
  unavailable(0xFF9B95A1, 0xFFFFFFFF, 0xFFFFFFFF);

  const PinTone(this.fill, this.glyph, this.rim);

  final int fill, glyph, rim;
}

/// A device in the 3D home.
class HouseDevice {
  const HouseDevice({
    required this.id,
    required this.room,
    required this.label,
    required this.icon,
    required this.spot,
    this.tone = PinTone.active,
    this.look = const DeviceLook(),
  });

  /// Its `Space.deviceKeyOf`.
  final String id;

  /// The [RoomPlan] it's drawn in.
  final String room;

  /// For screen readers — "Smart TV, on".
  final String label;
  final IconData icon;
  final DeviceSpot spot;
  final PinTone tone;
  final DeviceLook look;
}

/// A room's name, written on its floor.
class HouseRoom {
  const HouseRoom({required this.plan, required this.name});

  final RoomPlan plan;
  final String name;
}

/// Everything the picture depends on, as it is this instant. The view moves
/// it along and calls [changed] to have it drawn.
class HouseScene extends ChangeNotifier {
  CameraPose pose = const CameraPose(
    yaw: 0,
    pitch: 0.9,
    distance: 30,
    target: Point3(6, 4.5, 0),
  );
  Size size = Size.zero;

  List<HouseRoom> rooms = const [];
  List<HouseDevice> devices = const [];

  /// How far each device has got towards its [HouseDevice.look].
  final Map<String, DeviceLook> looks = {};

  /// How much each room stands out, 0 to 1; the others fade.
  final Map<String, double> focus = {};

  /// How much each pin stands out: 0 hidden, 1 as usual, more when picked.
  final Map<String, double> pins = {};

  void changed() => notifyListeners();

  double get anyFocus => focus.values.fold(0, math.max);

  double focusOf(String? room) => focus[room] ?? 0;

  /// How much of [room]'s colour is washed out.
  double fadeOf(String? room) => anyFocus * (1 - focusOf(room)) * 0.76;

  DeviceLook lookOf(HouseDevice device) => looks[device.id] ?? device.look;

  Projection get projection => Projection(pose, size);

  /// Where the round part of [device]'s pin is, and its radius.
  (Offset, double)? pinOf(HouseDevice device, Projection view) {
    final shown = pins[device.id] ?? 1;
    final pin = device.spot.pin;
    final tip = view.point(pin.x, pin.y, pin.z);
    if (tip == null) return null;
    final r =
        (view.scaleAtPoint * 0.26).clamp(9.5, 15.0) *
        (shown <= 1 ? 0.6 + 0.4 * shown : shown);
    return (tip.translate(0, -r * 1.5), r);
  }

  /// How big a room's name is written, where [view] just projected it.
  static double nameSize(Projection view) =>
      (view.scaleAtPoint * 0.44).clamp(10.5, 17.0);

  /// Whether the finger is on a room's name.
  bool _isOnName(Offset at, Projection view) => rooms.any((room) {
    final (x, y) = room.plan.label;
    final middle = view.point(x, y, 0);
    if (middle == null) return false;
    final size = nameSize(view);
    return Rect.fromCenter(
      center: middle,
      width: size * 0.56 * room.name.length,
      height: size * 1.5,
    ).contains(at);
  });

  /// The device at [at]: a pin under the finger, or near it unless it's on
  /// a room's name; or, in a room that stands out, the device itself.
  HouseDevice? deviceAt(Offset at) {
    final view = projection;
    final reach = _isOnName(at, view) ? 0.0 : 19.0;
    HouseDevice? best;
    var nearest = double.infinity;
    for (final device in devices) {
      if ((pins[device.id] ?? 1) < 0.5) continue;
      final (centre, r) = pinOf(device, view) ?? (Offset.infinite, 0.0);
      final distance = (centre - at).distance;
      if (distance < math.max(r + 1, reach) && distance < nearest) {
        nearest = distance;
        best = device;
      }
    }
    if (best != null) return best;
    for (final device in devices) {
      if (focusOf(device.room) < 0.5 || (pins[device.id] ?? 1) < 0.5) continue;
      final shape = modelOf(device.spot, lookOf(device));
      for (final part in shape) {
        if (_screenRect(part.bounds, view)?.contains(at) ?? false) {
          return device;
        }
      }
    }
    return null;
  }

  /// The room whose floor shows at [at].
  HouseRoom? roomAt(Offset at) {
    final spot = projection.floorAt(at);
    if (spot == null) return null;
    return rooms
        .where((room) => room.plan.floor.containsFloor(spot.dx, spot.dy))
        .firstOrNull;
  }

  static Rect? _screenRect(Bounds b, Projection view) {
    Rect? rect;
    for (final x in [b.minX, b.maxX]) {
      for (final y in [b.minY, b.maxY]) {
        for (final z in [b.minZ, b.maxZ]) {
          final p = view.point(x, y, z);
          if (p == null) return null;
          final at = Rect.fromCircle(center: p, radius: 0);
          rect = rect?.expandToInclude(at) ?? at;
        }
      }
    }
    return rect;
  }
}

/// Draws a [HouseScene]: the ground, the floors with the light on them,
/// everything standing on them from back to front, and then the names and
/// pins.
class HousePainter extends CustomPainter {
  HousePainter(this.scene, {required this.onRoom, required this.onDevice})
    : super(repaint: scene);

  final HouseScene scene;
  final ValueChanged<HouseRoom> onRoom;
  final ValueChanged<HouseDevice> onDevice;

  static MeshBuffer? _spare;
  static final Map<String, List<Prism>> _furniture = {};
  static final Map<Object, TextPainter> _texts = {};

  static List<Prism> _furnitureOf(RoomPlan room) =>
      _furniture[room.id] ??= room.furniture();

  @override
  void paint(Canvas canvas, Size size) {
    final view = scene.projection;
    final mesh = _spare ?? MeshBuffer(view);
    _spare = null;
    mesh.clear(view);
    _ground(mesh);
    for (final room in scene.rooms) {
      _floor(mesh, room.plan);
    }
    _standing(mesh, view);
    mesh.paint(canvas);
    _spare = mesh;
    _names(canvas, view);
    _pins(canvas, view);
  }

  // ----------------------------------------------------------------- ground

  void _ground(MeshBuffer out) {
    const b = FloorPlan.bounds;
    // A soft shadow on the page around the slab.
    _softRect(out, b.minX, b.minY, b.maxX, b.maxY, -0.2, 0.7, 0x2A5A3A5C);
    Prism.box(b.minX, b.minY, b.maxX, b.maxY, -0.2, 0, 0xFFF1EAF3).addTo(out);
  }

  /// A rectangle of [color] whose edges run out over [soft] metres.
  static void _softRect(
    MeshBuffer out,
    double x0,
    double y0,
    double x1,
    double y1,
    double z,
    double soft,
    int color,
  ) {
    final clear = color & 0x00FFFFFF;
    // Round the edge anticlockwise, a quarter turn at each corner.
    const steps = 4;
    final middleX = (x0 + x1) / 2, middleY = (y0 + y1) / 2;
    var lastX = x1, lastY = y0, lastOutX = x1 + soft, lastOutY = y0;
    for (final (cx, cy, from) in [
      (x1, y1, 0),
      (x0, y1, 1),
      (x0, y0, 2),
      (x1, y0, 3),
    ]) {
      for (var i = 0; i <= steps; i++) {
        final a = (from + i / steps) * math.pi / 2;
        final outX = cx + math.cos(a) * soft, outY = cy + math.sin(a) * soft;
        if (i == 0) {
          out
            ..shadedTriangle(
              z,
              middleX,
              middleY,
              color,
              lastX,
              lastY,
              color,
              cx,
              cy,
              color,
            )
            ..shadedTriangle(
              z,
              lastX,
              lastY,
              color,
              lastOutX,
              lastOutY,
              clear,
              outX,
              outY,
              clear,
            )
            ..shadedTriangle(
              z,
              lastX,
              lastY,
              color,
              outX,
              outY,
              clear,
              cx,
              cy,
              color,
            );
        } else {
          out.shadedTriangle(
            z,
            cx,
            cy,
            color,
            lastOutX,
            lastOutY,
            clear,
            outX,
            outY,
            clear,
          );
        }
        lastOutX = outX;
        lastOutY = outY;
      }
      lastX = cx;
      lastY = cy;
    }
  }

  // ----------------------------------------------------------------- floors

  void _floor(MeshBuffer out, RoomPlan room) {
    final fade = scene.fadeOf(room.id);
    final b = room.floor;
    final middle = shade(room.color, 1, fade);
    final edge = shade(room.color, 0.9, fade);
    // Darker along the walls.
    const rim = 0.55;
    final x0 = b.minX, x1 = b.maxX, y0 = b.minY, y1 = b.maxY;
    out
      ..quad(
        x0 + rim,
        y0 + rim,
        0,
        x1 - rim,
        y0 + rim,
        0,
        x1 - rim,
        y1 - rim,
        0,
        x0 + rim,
        y1 - rim,
        0,
        middle,
      )
      ..shadedQuad(
        x0,
        y0,
        0,
        edge,
        x1,
        y0,
        0,
        edge,
        x1 - rim,
        y0 + rim,
        0,
        middle,
        x0 + rim,
        y0 + rim,
        0,
        middle,
      )
      ..shadedQuad(
        x1,
        y0,
        0,
        edge,
        x1,
        y1,
        0,
        edge,
        x1 - rim,
        y1 - rim,
        0,
        middle,
        x1 - rim,
        y0 + rim,
        0,
        middle,
      )
      ..shadedQuad(
        x1,
        y1,
        0,
        edge,
        x0,
        y1,
        0,
        edge,
        x0 + rim,
        y1 - rim,
        0,
        middle,
        x1 - rim,
        y1 - rim,
        0,
        middle,
      )
      ..shadedQuad(
        x0,
        y1,
        0,
        edge,
        x0,
        y0,
        0,
        edge,
        x0 + rim,
        y0 + rim,
        0,
        middle,
        x0 + rim,
        y1 - rim,
        0,
        middle,
      );

    for (final rug in _furnitureOf(room).where((part) => part.isFlat)) {
      out.top(rug.outline, rug.z1, shade(rug.color, 1, fade));
    }

    for (final device in scene.devices) {
      if (device.room != room.id) continue;
      final level = scene.lookOf(device).level;
      if (level < 0.01) continue;
      for (final light in lightsOf(device.spot)) {
        _pool(out, room.floor, light, level * (1 - fade));
      }
    }

    // What stands on the floor shades it a little.
    final shadow = ((1 - fade) * 0x20).round() << 24 | 0x4A2B45;
    for (final prism in _furnitureOf(room)) {
      final p = prism.bounds;
      if (p.minZ > 0.02 || p.maxZ < 0.1) continue;
      const soft = 0.16;
      _softRect(
        out,
        math.max(p.minX, x0 + soft),
        math.max(p.minY, y0 + soft),
        math.min(p.maxX + 0.05, x1 - soft),
        math.min(p.maxY + 0.05, y1 - soft),
        0,
        soft,
        shadow,
      );
    }
  }

  /// Lamplight on the floor of [room], as far as its walls.
  void _pool(
    MeshBuffer out,
    Bounds room,
    (double, double, double) light,
    double strength,
  ) {
    final (x, y, reach) = light;
    const sides = 36;
    const warm = 0xFFDC82;
    int color(double r) {
      final near = (1 - r / reach).clamp(0.0, 1.0);
      return (math.pow(near, 1.6) * strength * 0xF4).round() << 24 | warm;
    }

    // How far a ray gets before a wall, or the end of the light.
    double until(double dx, double dy) {
      var t = reach;
      if (dx > 1e-6) t = math.min(t, (room.maxX - x) / dx);
      if (dx < -1e-6) t = math.min(t, (room.minX - x) / dx);
      if (dy > 1e-6) t = math.min(t, (room.maxY - y) / dy);
      if (dy < -1e-6) t = math.min(t, (room.minY - y) / dy);
      return t;
    }

    const rings = 5;
    for (var i = 0; i < sides; i++) {
      final a = 2 * math.pi * i / sides, b = 2 * math.pi * (i + 1) / sides;
      final ax = math.cos(a), ay = math.sin(a);
      final bx = math.cos(b), by = math.sin(b);
      final ta = until(ax, ay), tb = until(bx, by);
      for (var ring = 0; ring < rings; ring++) {
        final a0 = ta * ring / rings, a1 = ta * (ring + 1) / rings;
        final b0 = tb * ring / rings, b1 = tb * (ring + 1) / rings;
        out.shadedQuad(
          x + ax * a0,
          y + ay * a0,
          0,
          color(a0),
          x + ax * a1,
          y + ay * a1,
          0,
          color(a1),
          x + bx * b1,
          y + by * b1,
          0,
          color(b1),
          x + bx * b0,
          y + by * b0,
          0,
          color(b0),
        );
      }
    }
  }

  // --------------------------------------------------------- walls and rooms

  void _standing(MeshBuffer out, Projection view) {
    final solids = <(Solid, double)>[];
    final heights = <WallPlan, double>{};
    for (final wall in FloorPlan.walls) {
      final height = heights[wall] = _heightOf(wall, view);
      final fade = [
        if (wall.before != null) scene.fadeOf(wall.before),
        if (wall.after != null) scene.fadeOf(wall.after),
      ].reduce(math.min);
      for (final part in _wall(wall, height)) {
        solids.add((part, fade));
      }
    }
    for (final door in FloorPlan.doors) {
      final device = scene.devices
          .where((d) => d.id == door.deviceKey)
          .firstOrNull;
      final open = device == null ? 0.0 : scene.lookOf(device).open;
      solids.add((
        _door(door, open, hasLock: device != null),
        scene.fadeOf(door.room),
      ));
    }
    for (final room in scene.rooms) {
      solids.add((_contents(room.plan, heights), scene.fadeOf(room.plan.id)));
    }
    final order = backToFront([
      for (final (s, _) in solids) s.bounds,
    ], view.eye);
    for (final i in order) {
      final (solid, fade) = solids[i];
      solid.addTo(out, fade: fade);
    }
  }

  /// Outer walls between the camera and the rooms drop, so there's always a
  /// way to look in. The walls behind a room that stands out rise.
  double _heightOf(WallPlan wall, Projection view) {
    if (wall.kind == WallKind.railing) return 0.95;
    final towards = view.towardsCamera;
    // 1 when the wall's front or right side is turned to the camera.
    final facing = wall.side.dx * towards.dx + wall.side.dy * towards.dy;
    double nearSide(double outward) => _smooth((outward + 0.12) / 0.3);
    final flat = _smooth((view.pose.pitch - 1.15) / 0.38);
    if (wall.kind == WallKind.outer) {
      final near = nearSide(wall.after == null ? facing : -facing);
      final height =
          FloorPlan.wallHeight + (0.32 - FloorPlan.wallHeight) * near;
      return height + (0.5 - height) * flat;
    }
    var height = 1.0;
    void lean(String? room, double outward) {
      final focus = scene.focusOf(room) * (1 - flat);
      final near = nearSide(outward);
      final wanted = 2.15 + (0.32 - 2.15) * near;
      height += (wanted - height) * focus;
    }

    lean(wall.before, facing);
    lean(wall.after, -facing);
    return height + (0.5 - height) * flat;
  }

  static double _smooth(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  static const _wallColor = 0xFFFCF9FD, _wallTop = 0xFFE9DFEE;
  static const _glass = 0x6BA9D6EE;

  static Iterable<Prism> _wall(WallPlan wall, double height) sync* {
    const t = WallPlan.thickness / 2;
    Prism part(
      double from,
      double to,
      double z0,
      double z1,
      int color, {
      int? top,
      double thickness = t,
    }) => wall.isAcross
        ? Prism.box(
            from,
            wall.y0 - thickness,
            to,
            wall.y0 + thickness,
            z0,
            z1,
            color,
            topColor: top,
          )
        : Prism.box(
            wall.x0 - thickness,
            from,
            wall.x0 + thickness,
            to,
            z0,
            z1,
            color,
            topColor: top,
          );
    Prism solid(double from, double to, double z0, double z1) =>
        part(from, to, z0, z1, _wallColor, top: _wallTop);

    final start = wall.isAcross ? wall.x0 : wall.y0;
    final end = wall.isAcross ? wall.x1 : wall.y1;
    if (wall.kind == WallKind.railing) {
      yield part(start, end, 0, 0.1, _wallColor);
      yield part(start, end, 0.1, height - 0.06, _glass, thickness: 0.02);
      yield part(
        start,
        end,
        height - 0.06,
        height,
        _wallColor,
        thickness: 0.04,
      );
      return;
    }
    var at = start;
    for (final gap in wall.openings) {
      yield solid(at, gap.from, 0, height);
      if (gap.isWindow) {
        yield solid(gap.from, gap.to, 0, math.min(gap.sill, height));
        if (height > gap.sill + 0.02) {
          yield part(
            gap.from,
            gap.to,
            gap.sill,
            math.min(gap.head, height),
            _glass,
            thickness: 0.02,
          );
        }
      }
      if (height > gap.head + 0.02) {
        yield solid(gap.from, gap.to, gap.head, height);
      }
      at = gap.to;
    }
    yield solid(at, end, 0, height);
  }

  /// A door with its lock, swung [open], 0 to 1.
  static Solid _door(DoorPlan door, double open, {required bool hasLock}) {
    const thick = 0.05;
    final out = door.outside;
    // Along the wall from the hinge, before the door swings.
    final ax = out.dx == 0 ? 1.0 : 0.0, ay = out.dx == 0 ? 0.0 : 1.0;
    final angle = open * 1.36;
    final c = math.cos(angle), s = math.sin(angle);
    final ux = ax * c + out.dx * s, uy = ay * c + out.dy * s;
    final vx = -out.dx * c + ax * s, vy = -out.dy * c + ay * s;

    // From [u0] to [u1] along the door, and [v0] to [v1] through it, inside
    // being the larger.
    Prism slab(
      double u0,
      double u1,
      double v0,
      double v1,
      double z0,
      double z1,
      int color,
    ) {
      final corners = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)];
      final turned = ux * vy - uy * vx < 0;
      return Prism(
        Float64List.fromList([
          for (final (u, v) in turned ? corners.reversed : corners) ...[
            door.hingeX + ux * u + vx * v,
            door.hingeY + uy * u + vy * v,
          ],
        ]),
        z0,
        z1,
        color,
      );
    }

    final w = door.width;
    final leaf = slab(
      0.01,
      w - 0.01,
      0,
      thick,
      0.01,
      DoorPlan.height,
      0xFFC99B78,
    );
    final light = mix(0xFFF2EDF6, 0xFF5ED23A, open);
    // The lock and its handle, on both faces.
    List<Prism> lock(double near, double far) => [
      slab(w - 0.24, w - 0.1, near, far, 0.92, 1.34, 0xFF37313E),
      slab(w - 0.215, w - 0.125, near, far, 1.36, 1.41, light),
    ];
    final outside = hasLock ? lock(-0.045, 0) : const <Prism>[];
    final inside = hasLock ? lock(thick, thick + 0.045) : const <Prism>[];
    final b = [leaf, ...outside, ...inside].map((p) => p.bounds);
    final bounds = Bounds(
      b.map((b) => b.minX).reduce(math.min),
      b.map((b) => b.minY).reduce(math.min),
      0,
      b.map((b) => b.maxX).reduce(math.max),
      b.map((b) => b.maxY).reduce(math.max),
      DoorPlan.height,
    );
    return SolidGroup(bounds, (mesh, fade) {
      final eye = mesh.view.eye;
      final fromInside =
          (eye.x - door.hingeX) * vx + (eye.y - door.hingeY) * vy > 0;
      for (final part in [
        ...fromInside ? outside : inside,
        leaf,
        ...fromInside ? inside : outside,
      ]) {
        part.addTo(mesh, fade: fade);
      }
    });
  }

  /// The furniture and devices of [room], sorted among themselves.
  Solid _contents(RoomPlan room, Map<WallPlan, double> walls) {
    final parts = [
      ..._furnitureOf(room).where((part) => !part.isFlat),
      for (final device in scene.devices)
        if (device.room == room.id && !_hidden(device, room, walls))
          ...modelOf(device.spot, scene.lookOf(device)),
    ];
    return SolidGroup(room.floor, (mesh, fade) {
      final order = backToFront([
        for (final part in parts) part.bounds,
      ], mesh.view.eye);
      for (final i in order) {
        parts[i].addTo(mesh, fade: fade);
      }
    });
  }

  /// A device on a wall goes with it when it drops.
  static bool _hidden(
    HouseDevice device,
    RoomPlan room,
    Map<WallPlan, double> walls,
  ) {
    if (!device.spot.onWall) return false;
    final behind = device.spot.faces.opposite;
    final wall = FloorPlan.walls.where((wall) {
      final into = wall.after == room.id ? wall.side.opposite : wall.side;
      if (wall.after != room.id && wall.before != room.id) return false;
      if (into != behind) return false;
      final at = wall.isAcross ? device.spot.x : device.spot.y;
      return at >= (wall.isAcross ? wall.x0 : wall.y0) &&
          at <= (wall.isAcross ? wall.x1 : wall.y1);
    }).firstOrNull;
    return wall != null && walls[wall]! < device.spot.z + 0.2;
  }

  // --------------------------------------------------------- names and pins

  static TextPainter _text(Object key, String text, TextStyle style) {
    // One per size and colour in use; dropped once a flight has left many.
    if (_texts.length > 400) _texts.clear();
    return _texts[(key, style)] ??= TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
  }

  void _names(Canvas canvas, Projection view) {
    final any = scene.anyFocus;
    for (final room in scene.rooms) {
      final alpha = 1 - any * (1 - scene.focusOf(room.plan.id));
      if (alpha < 0.03) continue;
      final (x, y) = room.plan.label;
      final at = view.point(x, y, 0);
      if (at == null) continue;
      final size = HouseScene.nameSize(view);
      final text = _text(
        room.name,
        room.name,
        TextStyle(
          fontFamily: 'GEG',
          package: 'godrej_one_sdk',
          fontSize: (size * 2).round() / 2,
          fontWeight: FontWeight.w700,
          color: Color.fromRGBO(74, 43, 69, (alpha * 8.5).round() / 10),
        ),
      );
      text.paint(canvas, at - Offset(text.width / 2, text.height / 2));
    }
  }

  void _pins(Canvas canvas, Projection view) {
    final placed = [
      for (final device in scene.devices)
        if (scene.pinOf(device, view) case final (Offset, double) pin)
          (device, pin.$1, pin.$2),
    ]..sort((a, b) => a.$2.dy.compareTo(b.$2.dy));
    for (final (device, centre, r) in placed) {
      final shown = scene.pins[device.id] ?? 1;
      if (shown < 0.03) continue;
      _pin(canvas, device, centre, r, math.min(1, shown));
    }
  }

  static void _pin(
    Canvas canvas,
    HouseDevice device,
    Offset centre,
    double r,
    double alpha,
  ) {
    Color tint(int color) => Color(color).withValues(alpha: alpha);
    final tip = centre.translate(0, r * 1.5);
    canvas.drawOval(
      Rect.fromCenter(center: tip, width: r * 0.8, height: r * 0.36),
      Paint()..color = const Color(0xFF3A1430).withValues(alpha: 0.28 * alpha),
    );
    // A drop: most of a circle, its sides meeting at the tip.
    const spread = 0.62;
    final drop = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        centre.dx - r * 0.35,
        centre.dy + r * 1.12,
        centre.dx - r * math.sin(spread + 0.35),
        centre.dy + r * math.cos(spread + 0.35),
      )
      ..arcTo(
        Rect.fromCircle(center: centre, radius: r),
        math.pi / 2 + spread + 0.35,
        2 * math.pi - 2 * (spread + 0.35),
        false,
      )
      ..quadraticBezierTo(
        centre.dx + r * 0.35,
        centre.dy + r * 1.12,
        tip.dx,
        tip.dy,
      )
      ..close();
    canvas
      ..drawPath(drop, Paint()..color = tint(device.tone.fill))
      ..drawPath(
        drop,
        Paint()
          ..color = tint(device.tone.rim)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = r * 0.12,
      );
    final icon = device.icon;
    final glyph = _text(
      icon,
      String.fromCharCode(icon.codePoint),
      TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: (r * 2.4).round() / 2,
        height: 1,
        color: Color(
          device.tone.glyph,
        ).withValues(alpha: (alpha * 10).round() / 10),
      ),
    );
    glyph.paint(canvas, centre - Offset(glyph.width / 2, glyph.height / 2));
  }

  // ---------------------------------------------------------- accessibility

  /// The rooms and pins, for a screen reader.
  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final view = scene.projection;
    CustomPainterSemantics button(
      String key,
      Offset at,
      double radius,
      String label,
      VoidCallback onTap,
    ) => CustomPainterSemantics(
      key: ValueKey(key),
      rect: Rect.fromCircle(center: at, radius: radius),
      properties: SemanticsProperties(
        button: true,
        label: label,
        textDirection: TextDirection.ltr,
        onTap: onTap,
      ),
    );
    return [
      for (final room in scene.rooms)
        if (view.point(room.plan.label.$1, room.plan.label.$2, 0)
            case final Offset at)
          button(room.plan.id, at, 24, room.name, () => onRoom(room)),
      for (final device in scene.devices)
        if ((scene.pins[device.id] ?? 1) >= 0.5)
          if (scene.pinOf(device, view) case final (Offset, double) pin)
            button(
              device.id,
              pin.$1,
              math.max(pin.$2, 20),
              device.label,
              () => onDevice(device),
            ),
    ];
  };

  @override
  bool shouldRepaint(HousePainter old) => old.scene != scene;

  /// The view is rebuilt when the house comes to rest.
  @override
  bool shouldRebuildSemantics(HousePainter old) => true;
}
