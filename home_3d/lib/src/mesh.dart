import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:home_3d/src/camera.dart';

/// Something with a place in the drawing order.
abstract class Solid {
  Bounds get bounds;

  /// Adds the faces that show to [out]. [fade] blends it into the page: 0
  /// draws it in full, 1 not at all.
  void addTo(MeshBuffer out, {double fade = 0});
}

/// An upright shape: a convex outline on the floor, raised from [z0] to
/// [z1]. A box is one with four corners.
class Prism implements Solid {
  Prism(this.outline, this.z0, this.z1, this.color, {int? topColor})
    : topColor = topColor ?? color,
      bounds = _boundsOf(outline, z0, z1);

  Prism.box(
    double x0,
    double y0,
    double x1,
    double y1,
    double z0,
    double z1,
    int color, {
    int? topColor,
  }) : this(
         Float64List.fromList([x0, y0, x1, y0, x1, y1, x0, y1]),
         z0,
         z1,
         color,
         topColor: topColor,
       );

  /// A round one: a lampshade, a pot, a table.
  factory Prism.round(
    double x,
    double y,
    double radius,
    double z0,
    double z1,
    int color, {
    int sides = 12,
  }) {
    final outline = Float64List(sides * 2);
    for (var i = 0; i < sides; i++) {
      final a = 2 * math.pi * i / sides;
      outline[i * 2] = x + radius * math.cos(a);
      outline[i * 2 + 1] = y + radius * math.sin(a);
    }
    return Prism(outline, z0, z1, color);
  }

  /// x and y of each corner, going the same way round as (0, 0), (1, 0),
  /// (1, 1), (0, 1).
  final Float64List outline;
  final double z0, z1;

  /// As `0xAARRGGBB`.
  final int color, topColor;

  @override
  final Bounds bounds;

  /// Rugs, mats and floorboards: part of the floor, so light falls on them
  /// too.
  bool get isFlat => z1 < 0.02;

  static Bounds _boundsOf(Float64List outline, double z0, double z1) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (var i = 0; i < outline.length; i += 2) {
      minX = math.min(minX, outline[i]);
      maxX = math.max(maxX, outline[i]);
      minY = math.min(minY, outline[i + 1]);
      maxY = math.max(maxY, outline[i + 1]);
    }
    return Bounds(minX, minY, z0, maxX, maxY, z1);
  }

  /// The camera is always above the house, so the underside never shows.
  @override
  void addTo(MeshBuffer out, {double fade = 0}) {
    final eye = out.view.eye;
    final n = outline.length;
    for (var i = 0; i < n; i += 2) {
      final x0 = outline[i], y0 = outline[i + 1];
      final x1 = outline[(i + 2) % n], y1 = outline[(i + 3) % n];
      // Outward, for corners going round this way.
      final nx = y1 - y0, ny = x0 - x1;
      if ((eye.x - x0) * nx + (eye.y - y0) * ny <= 0) continue;
      final length = math.sqrt(nx * nx + ny * ny);
      out.quad(
        x0,
        y0,
        z0,
        x1,
        y1,
        z0,
        x1,
        y1,
        z1,
        x0,
        y0,
        z1,
        out.shade(color, sideLight(nx / length, ny / length), fade),
      );
    }
    if (eye.z > z1) out.top(outline, z1, out.shade(topColor, 1, fade));
  }
}

/// Several solids that always stay together, already in an order of their
/// own.
class SolidGroup implements Solid {
  SolidGroup(this.bounds, this.draw);

  @override
  final Bounds bounds;
  final void Function(MeshBuffer out, double fade) draw;

  @override
  void addTo(MeshBuffer out, {double fade = 0}) => draw(out, fade);
}

/// How bright a wall facing ([nx], [ny]) is: the light comes from the front
/// left, softly.
double sideLight(double nx, double ny) => 0.9 + 0.045 * ny + 0.025 * nx;

/// [color] under [light], 1 being full. Shadows lean to violet rather than
/// grey, and [fade] blends the result into [page].
int _shade(int color, double light, double fade, int page) {
  final a = color >>> 24;
  var r = (color >> 16) & 0xFF, g = (color >> 8) & 0xFF, b = color & 0xFF;
  final dark = 1 - light;
  r = (r * (1 - dark * 1.02)).round();
  g = (g * (1 - dark * 1.16)).round();
  b = (b * (1 - dark * 0.86)).round();
  if (fade > 0) {
    r += ((((page >> 16) & 0xFF) - r) * fade).round();
    g += ((((page >> 8) & 0xFF) - g) * fade).round();
    b += (((page & 0xFF) - b) * fade).round();
  }
  return (a << 24) |
      (r.clamp(0, 255) << 16) |
      (g.clamp(0, 255) << 8) |
      b.clamp(0, 255);
}

/// [a] mixed with [t] of [b], alpha included.
int mix(int a, int b, double t) {
  if (t <= 0) return a;
  if (t >= 1) return b;
  int part(int shift) {
    final from = (a >> shift) & 0xFF, to = (b >> shift) & 0xFF;
    return (from + (to - from) * t).round() << shift;
  }

  return part(24) | part(16) | part(8) | part(0);
}

/// Collects coloured triangles, so a whole house is a single draw call.
class MeshBuffer {
  MeshBuffer(this.view);

  /// The camera it's drawn for.
  Projection view;

  /// What's behind the house, which faded things blend into.
  int page = 0xFFFAFAFA;

  /// [color] under [light], blended into the page by [fade].
  int shade(int color, double light, double fade) =>
      _shade(color, light, fade, page);

  Float32List _points = Float32List(12000);
  Int32List _colors = Int32List(6000);
  int _count = 0;

  int get triangles => _count ~/ 3;

  void clear(Projection next, {required int page}) {
    view = next;
    this.page = page;
    _count = 0;
  }

  void _reserve(int vertices) {
    if (_count + vertices <= _colors.length) return;
    final size = math.max(_colors.length * 2, _count + vertices);
    _points = Float32List(size * 2)..setAll(0, _points);
    _colors = Int32List(size)..setAll(0, _colors);
  }

  void _vertex(double x, double y, int color) {
    _points[_count * 2] = x;
    _points[_count * 2 + 1] = y;
    _colors[_count++] = color;
  }

  /// A flat four-cornered face.
  void quad(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
    double cx,
    double cy,
    double cz,
    double dx,
    double dy,
    double dz,
    int color,
  ) => shadedQuad(
    ax,
    ay,
    az,
    color,
    bx,
    by,
    bz,
    color,
    cx,
    cy,
    cz,
    color,
    dx,
    dy,
    dz,
    color,
  );

  /// A face whose colour runs between its corners'.
  void shadedQuad(
    double ax,
    double ay,
    double az,
    int aColor,
    double bx,
    double by,
    double bz,
    int bColor,
    double cx,
    double cy,
    double cz,
    int cColor,
    double dx,
    double dy,
    double dz,
    int dColor,
  ) {
    if (!view.project(ax, ay, az)) return;
    final x0 = view.px, y0 = view.py;
    if (!view.project(bx, by, bz)) return;
    final x1 = view.px, y1 = view.py;
    if (!view.project(cx, cy, cz)) return;
    final x2 = view.px, y2 = view.py;
    if (!view.project(dx, dy, dz)) return;
    final x3 = view.px, y3 = view.py;
    _reserve(6);
    _vertex(x0, y0, aColor);
    _vertex(x1, y1, bColor);
    _vertex(x2, y2, cColor);
    _vertex(x0, y0, aColor);
    _vertex(x2, y2, cColor);
    _vertex(x3, y3, dColor);
  }

  /// A level triangle at height [z], its colour running between its corners'.
  void shadedTriangle(
    double z,
    double ax,
    double ay,
    int aColor,
    double bx,
    double by,
    int bColor,
    double cx,
    double cy,
    int cColor,
  ) {
    if (!view.project(ax, ay, z)) return;
    final x0 = view.px, y0 = view.py;
    if (!view.project(bx, by, z)) return;
    final x1 = view.px, y1 = view.py;
    if (!view.project(cx, cy, z)) return;
    _reserve(3);
    _vertex(x0, y0, aColor);
    _vertex(x1, y1, bColor);
    _vertex(view.px, view.py, cColor);
  }

  /// A level face at height [z].
  void top(Float64List outline, double z, int color) {
    if (!view.project(outline[0], outline[1], z)) return;
    final x0 = view.px, y0 = view.py;
    if (!view.project(outline[2], outline[3], z)) return;
    var x1 = view.px, y1 = view.py;
    _reserve(outline.length ~/ 2 * 3);
    for (var i = 4; i < outline.length; i += 2) {
      if (!view.project(outline[i], outline[i + 1], z)) return;
      final x2 = view.px, y2 = view.py;
      _vertex(x0, y0, color);
      _vertex(x1, y1, color);
      _vertex(x2, y2, color);
      x1 = x2;
      y1 = y2;
    }
  }

  void paint(Canvas canvas) {
    if (_count == 0) return;
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_points, 0, _count * 2),
      colors: Int32List.sublistView(_colors, 0, _count),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }
}

/// The order to draw [boxes] in, so that nothing is painted over by
/// something behind it as seen from [eye]. Boxes must not overlap.
///
/// Two boxes that don't overlap have a gap between them along some axis,
/// and the one on the camera's side of it can't be hidden by the other.
/// That settles every pair; this puts the pairs in one line.
List<int> backToFront(List<Bounds> boxes, Point3 eye) {
  final n = boxes.length;
  final waitingFor = List.filled(n, 0);
  final hiders = List.generate(n, (_) => <int>[]);
  for (var a = 0; a < n; a++) {
    for (var b = a + 1; b < n; b++) {
      final aHides = mayHide(boxes[a], boxes[b], eye);
      final bHides = mayHide(boxes[b], boxes[a], eye);
      if (aHides == bHides) continue;
      if (aHides) {
        hiders[b].add(a);
        waitingFor[a]++;
      } else {
        hiders[a].add(b);
        waitingFor[b]++;
      }
    }
  }
  double distance(int i) {
    final b = boxes[i];
    final dx = (b.minX + b.maxX) / 2 - eye.x;
    final dy = (b.minY + b.maxY) / 2 - eye.y;
    final dz = (b.minZ + b.maxZ) / 2 - eye.z;
    return dx * dx + dy * dy + dz * dz;
  }

  final left = List.generate(n, (i) => i)
    ..sort((a, b) => distance(b).compareTo(distance(a)));
  final order = <int>[];
  while (left.isNotEmpty) {
    // With nothing behind it left to draw; the farthest, should three or
    // more ever hide each other in a ring.
    var at = left.indexWhere((i) => waitingFor[i] == 0);
    if (at < 0) at = 0;
    final next = left.removeAt(at);
    order.add(next);
    for (final hider in hiders[next]) {
      waitingFor[hider]--;
    }
  }
  return order;
}

/// Whether [a] could cover part of [b], seen from [eye].
bool mayHide(Bounds a, Bounds b, Point3 eye) {
  const slack = 1e-3;
  bool apart(double aMin, double aMax, double bMin, double bMax, double e) =>
      (aMax <= bMin + slack && e > aMax) || (bMax <= aMin + slack && e < aMin);
  return !apart(a.minX, a.maxX, b.minX, b.maxX, eye.x) &&
      !apart(a.minY, a.maxY, b.minY, b.maxY, eye.y) &&
      !apart(a.minZ, a.maxZ, b.minZ, b.maxZ, eye.z);
}
