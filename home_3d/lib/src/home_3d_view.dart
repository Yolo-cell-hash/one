import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:home_3d/src/camera.dart';
import 'package:home_3d/src/device_models.dart';
import 'package:home_3d/src/floor_plan.dart';
import 'package:home_3d/src/house_device.dart';
import 'package:home_3d/src/house_painter.dart';
import 'package:home_3d/src/theme.dart';

/// The house, to turn, zoom and tap. It draws a frame only while something
/// moves.
///
/// What's picked — a [room], a [device] in it — belongs to your page; the
/// camera flies there when it changes. The view fills the space it's given
/// and has no background of its own.
class Home3DView extends StatefulWidget {
  const Home3DView({
    super.key,
    required this.house,
    this.devices = const [],
    this.theme = const Home3DTheme(),
    this.room,
    this.device,
    this.flat = false,
    this.highlighted,
    this.padding = EdgeInsets.zero,
    this.resets = 0,
    this.onRoom,
    this.onDevice,
    this.onOutside,
  });

  final FloorPlan house;
  final List<HouseDevice> devices;
  final Home3DTheme theme;

  /// The id of the picked room and device.
  final String? room, device;

  /// Seen from straight above, as a flat plan.
  final bool flat;

  /// The devices to point out; `null` for all.
  final Set<String>? highlighted;

  /// What your page covers of the view, with a panel or buttons: the house
  /// is framed in the rest.
  final EdgeInsets padding;

  /// Raise it to bring the camera back to where it started.
  final int resets;

  /// A tap on a room's floor, or on a device or its pin.
  final ValueChanged<RoomPlan>? onRoom;
  final ValueChanged<HouseDevice>? onDevice;

  /// A tap beside the house.
  final VoidCallback? onOutside;

  @override
  State<Home3DView> createState() => _Home3DViewState();
}

class _Home3DViewState extends State<Home3DView>
    with SingleTickerProviderStateMixin {
  static const _homeYaw = 0.8, _homePitch = 0.88;
  static const _minPitch = 0.5, _maxPitch = 1.25;
  static const _flightTime = 0.75;

  final HouseScene _scene = HouseScene();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  /// The flight in progress, and how far along it is.
  CameraPose? _from, _to;
  double _flight = 0;

  /// Turns on for a moment after a flick, in radians a second.
  Offset _spin = Offset.zero;

  /// The gesture so far.
  double _scale = 1, _rotation = 0;

  bool _reduceMotion = false;

  /// The app's own.
  TextStyle _font = const TextStyle();

  TextStyle get _labelStyle {
    final style = widget.theme.labelStyle;
    return style.fontFamily != null
        ? style
        : style.copyWith(
            fontFamily: _font.fontFamily,
            fontFamilyFallback: _font.fontFamilyFallback,
          );
  }

  /// The farthest out the camera goes.
  double _homeDistance = 30;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _font = DefaultTextStyle.of(context).style;
    if (!_scene.size.isEmpty) _update();
  }

  @override
  void didUpdateWidget(Home3DView old) {
    super.didUpdateWidget(old);
    if (_scene.size.isEmpty) return;
    // A plan made anew on every build is still the same house.
    final reset =
        old.resets != widget.resets ||
        old.house.width != widget.house.width ||
        old.house.depth != widget.house.depth;
    if (reset ||
        old.room != widget.room ||
        old.device != widget.device ||
        old.flat != widget.flat ||
        old.padding != widget.padding) {
      _flyTo(_poseFor(reset: reset || old.flat != widget.flat));
    }
    _update();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scene.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------------- camera

  Rect get _area {
    final area = widget.padding.deflateRect(Offset.zero & _scene.size);
    return area.width > 60 && area.height > 60
        ? area.deflate(6)
        : Offset.zero & _scene.size;
  }

  /// Where the camera goes for what's picked. It keeps looking from the
  /// side the resident turned to, unless it's a [reset].
  CameraPose _poseFor({bool reset = false}) {
    final current = _to ?? _scene.pose;
    final kept = reset || current.pitch > _maxPitch ? null : current;
    final yaw = widget.flat ? 0.0 : kept?.yaw ?? _homeYaw;
    final pitch = widget.flat
        ? CameraPose.straightDown
        : kept?.pitch ?? _homePitch;
    CameraPose frame(Bounds box, double yaw, double pitch) =>
        CameraPose.framing(
          box,
          yaw: yaw,
          pitch: pitch,
          size: _scene.size,
          area: _area,
        );

    final room = widget.room == null ? null : widget.house.room(widget.room!);
    final spot = widget.device == null
        ? null
        : placeDevices(
            widget.house,
            widget.devices,
          ).where((d) => d.id == widget.device).firstOrNull?.spot;
    if (spot != null) {
      final pin = spot.pin;
      const r = 1.25;
      return frame(
        Bounds(pin.x - r, pin.y - r, pin.z - 1, pin.x + r, pin.y + r, pin.z),
        widget.flat ? 0 : _towards(spot.faces, yaw),
        widget.flat ? pitch : math.min(pitch, 0.78),
      );
    }
    if (room != null) {
      final b = room.floor;
      return frame(
        Bounds(b.minX, b.minY, 0, b.maxX, b.maxY, 1.7),
        yaw,
        widget.flat ? pitch : math.min(pitch, 0.82),
      );
    }
    final home = frame(widget.house.bounds, yaw, pitch);
    _homeDistance = home.distance;
    return home;
  }

  /// [yaw], turned as little as it takes to see something that faces [side]
  /// from the front.
  static double _towards(Side side, double yaw) {
    final straight = math.atan2(-side.dx, side.dy);
    var off = (yaw - straight) % (2 * math.pi);
    if (off > math.pi) off -= 2 * math.pi;
    return straight + off.clamp(-0.62, 0.62);
  }

  void _flyTo(CameraPose pose) {
    _spin = Offset.zero;
    if (_reduceMotion) {
      _to = null;
      _scene.pose = pose;
      _rest();
      return;
    }
    _from = _scene.pose;
    _to = pose;
    _flight = 0;
    _wake();
  }

  /// The camera within its limits: never lost, never upside down.
  CameraPose _limited(CameraPose pose) {
    final b = widget.house.bounds;
    return pose.copyWith(
      pitch: widget.flat
          ? CameraPose.straightDown
          : pose.pitch.clamp(_minPitch, _maxPitch),
      distance: pose.distance.clamp(_homeDistance * 0.2, _homeDistance * 1.3),
      target: Point3(
        pose.target.x.clamp(b.minX, b.maxX),
        pose.target.y.clamp(b.minY, b.maxY),
        pose.target.z,
      ),
    );
  }

  // --------------------------------------------------------------- movement

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration now) {
    // A long gap, such as a hitch, counts as one ordinary frame.
    final dt = math.min(0.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    var moving = false;

    if (_to case final to?) {
      _flight = math.min(1, _flight + dt / _flightTime);
      _scene.pose = CameraPose.lerp(
        _from!,
        to,
        Curves.easeInOutCubic.transform(_flight),
      );
      if (_flight >= 1) {
        _scene.pose = to;
        _to = null;
      }
      moving = true;
    } else if (_spin != Offset.zero) {
      final pose = _scene.pose;
      _scene.pose = _limited(
        pose.copyWith(
          yaw: pose.yaw + _spin.dx * dt,
          pitch: pose.pitch + _spin.dy * dt,
        ),
      );
      _spin *= math.exp(-4.2 * dt);
      if (_spin.distance < 0.02) _spin = Offset.zero;
      moving = true;
    }

    moving = _glide(dt) || moving;
    _scene.changed();
    if (!moving) _rest();
  }

  /// Draws the last frame, and tells a screen reader where things are now.
  void _rest() {
    _ticker.stop();
    _scene.changed();
    if (mounted) setState(() {});
  }

  double _roomFocus(RoomPlan room) => room.id == widget.room ? 1 : 0;

  double _pinSize(HouseDevice device) {
    if (device.id == widget.device) return 1.28;
    if (widget.device != null) return device.room == widget.room ? 0.3 : 0;
    if (widget.highlighted case final shown?) {
      return shown.contains(device.id) ? 1.14 : 0.14;
    }
    return widget.room == null || widget.room == device.room ? 1 : 0;
  }

  /// Moves lights, doors, rooms and pins [dt] seconds nearer to where they
  /// belong. `false` once they're all there.
  bool _glide(double dt) {
    var moving = false;
    double step(double at, double to, double seconds) {
      if (at == to) return to;
      moving = true;
      // Eases out, and arrives rather than creeping up forever.
      final left = (to - at).abs();
      final by = math.max(
        left * (1 - math.exp(-dt * 3 / seconds)),
        dt / seconds * 0.3,
      );
      return by >= left ? to : at + (to - at).sign * by;
    }

    for (final room in _scene.rooms) {
      final id = room.id;
      _scene.focus[id] = step(_scene.focusOf(id), _roomFocus(room), 0.6);
    }
    for (final device in _scene.devices) {
      final to = device.look;
      final at = _scene.lookOf(device);
      if (at.on != to.on || at.level != to.level || at.open != to.open) {
        _scene.looks[device.id] = DeviceLook(
          on: step(at.on, to.on, 0.35),
          level: step(at.level, to.level, 0.35),
          open: step(at.open, to.open, 0.8),
        );
      }
      _scene.pins[device.id] = step(
        _scene.pins[device.id] ?? 1,
        _pinSize(device),
        0.35,
      );
    }
    return moving;
  }

  /// Takes over the page's rooms and devices, and sets off towards them.
  void _update({bool atOnce = false}) {
    _scene
      ..house = widget.house
      ..theme = widget.theme
      ..labelStyle = _labelStyle
      ..devices = placeDevices(widget.house, widget.devices);
    final ids = {for (final device in _scene.devices) device.id};
    _scene.looks.removeWhere((id, _) => !ids.contains(id));
    _scene.pins.removeWhere((id, _) => !ids.contains(id));
    for (final device in _scene.devices) {
      _scene.looks[device.id] ??= device.look;
    }
    if (atOnce || _reduceMotion) {
      for (final room in _scene.rooms) {
        _scene.focus[room.id] = _roomFocus(room);
      }
      for (final device in _scene.devices) {
        _scene.looks[device.id] = device.look;
        _scene.pins[device.id] = _pinSize(device);
      }
      // Drawn with the build that's under way.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scene.changed();
      });
    } else {
      _wake();
    }
  }

  void _resize(Size size) {
    if (size == _scene.size) return;
    final first = _scene.size.isEmpty;
    _scene.size = size;
    _to = null;
    final home = _poseFor(reset: first);
    _scene.pose = home;
    if (!first) return;
    _update(atOnce: true);
    if (_reduceMotion) return;
    // Comes in from a little farther, turning.
    _scene.pose = home.copyWith(
      yaw: home.yaw - 0.55,
      pitch: math.min(CameraPose.straightDown, home.pitch + 0.22),
      distance: home.distance * 1.28,
    );
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _flyTo(home);
    });
  }

  // --------------------------------------------------------------- gestures

  void _start(ScaleStartDetails details) {
    _to = null;
    _spin = Offset.zero;
    _scale = 1;
    _rotation = 0;
  }

  void _move(ScaleUpdateDetails details) {
    var pose = _scene.pose;
    final finger = details.localFocalPoint;
    if (details.pointerCount < 2 && !widget.flat) {
      final d = details.focalPointDelta;
      _scene.pose = _limited(
        pose.copyWith(
          yaw: pose.yaw + d.dx * _turnRate,
          pitch: pose.pitch + d.dy * _turnRate * 0.8,
        ),
      );
    } else {
      // The floor under the fingers stays under them.
      final held = _scene.projection.floorAt(finger - details.focalPointDelta);
      pose = _limited(
        pose.copyWith(
          distance: pose.distance * _scale / details.scale,
          yaw: widget.flat ? null : pose.yaw + (details.rotation - _rotation),
        ),
      );
      _scale = details.scale;
      _rotation = details.rotation;
      final now = Projection(pose, _scene.size).floorAt(finger);
      if (held != null && now != null) {
        final t = pose.target;
        pose = pose.copyWith(
          target: Point3(t.x + held.dx - now.dx, t.y + held.dy - now.dy, t.z),
        );
      }
      _scene.pose = _limited(pose);
    }
    _scene.changed();
  }

  /// Radians a pixel: a swipe across the view turns the house halfway.
  double get _turnRate => math.pi / math.max(300, _scene.size.shortestSide);

  void _end(ScaleEndDetails details) {
    if (details.pointerCount == 0 && !widget.flat && !_reduceMotion) {
      final v = details.velocity.pixelsPerSecond;
      final spin = Offset(v.dx, v.dy * 0.5) * _turnRate;
      if (_scale == 1 && spin.distance > 0.4) {
        _spin = spin / math.max(1, spin.distance / 5);
        _wake();
        return;
      }
    }
    setState(() {});
  }

  void _tap(TapUpDetails details) {
    final at = details.localPosition;
    if (_scene.deviceAt(at) case final device?) {
      widget.onDevice?.call(device);
    } else if (_scene.roomAt(at) case final room?) {
      widget.onRoom?.call(room);
    } else {
      widget.onOutside?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _resize(constraints.biggest);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onScaleStart: _start,
          onScaleUpdate: _move,
          onScaleEnd: _end,
          onTapUp: _tap,
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: HousePainter(
                _scene,
                onRoom: (room) => widget.onRoom?.call(room),
                onDevice: (device) => widget.onDevice?.call(device),
              ),
            ),
          ),
        );
      },
    );
  }
}
