# home_3d

An interactive 3D home for Flutter apps. Residents turn, zoom and tap a model
of their house: rooms with their furniture, and smart devices that show what
they're doing. Lamps light the floor, doors swing open, screens light up.

![The whole house, an open door, and a device of the app's own design](doc/screenshot.png)

- **Nothing else to install.** It's drawn on Flutter's own canvas: no 3D
  engine, no web view, no native code, no permissions.
- **Easy on the battery.** It draws a frame only while something moves.
- **Yours to shape.** The house, the devices, the colours and the font are
  all passed in. The package keeps no state of your app and makes no network
  calls.
- **Accessible.** Rooms and devices are there for screen readers, and
  "reduce motion" is respected.

Products are simple mock-ups made of boxes and cylinders. It doesn't load 3D
files such as GLB or OBJ.

## Install

Needs Flutter 3.44 / Dart 3.12 or later. Pick one:

**From a folder.** Copy the `home_3d` folder next to your app:

```yaml
dependencies:
  home_3d:
    path: ../home_3d
```

**From git.** `path` is where the package is in the repository; leave it out
if `home_3d` has a repository of its own:

```yaml
dependencies:
  home_3d:
    git:
      url: https://github.com/<owner>/<repository>.git
      path: home_3d
      ref: main # better: a tag or commit, so it only changes when you say so
```

Then run `flutter pub get`, and import it. If it's a package of yours that
uses `home_3d`, run `flutter pub get` in each app that uses that package too:
until then their builds stop with "Undefined name 'Prism'" and the like.


```dart
import 'package:home_3d/home_3d.dart';
```

## Quick start

A complete app: two rooms, a lamp and a front door. Tapping a room flies in,
and tapping a device switches it.

```dart
import 'package:flutter/material.dart';
import 'package:home_3d/home_3d.dart';

void main() => runApp(const MaterialApp(home: MyHome()));

// 1. The house. The walls follow from where the rooms are.
final house = FloorPlan.fromRooms(
  [
    RoomPlan.rect(
      id: 'living', name: 'Living room', color: 0xFFCDE7C6,
      left: 0, back: 0, width: 5, depth: 4,
      furniture: () => [
        Prism.box(1.5, 2.6, 3.5, 3.4, 0, 0.45, 0xFF8FB98A), // a sofa
        ...plant(0.5, 0.5),
      ],
      spots: {'lamp': const DeviceSpot(DeviceModel.pendant, 2.5, 1.6, 1.95)},
    ),
    RoomPlan.rect(
      id: 'hall', name: 'Hall', color: 0xFFF5CCDE,
      left: 5, back: 0, width: 3, depth: 4,
    ),
  ],
  doorways: [('living', 'hall')],
  entrances: [
    const EntranceDoor(room: 'hall', side: Side.front, lockId: 'door'),
  ],
);

class MyHome extends StatefulWidget {
  const MyHome({super.key});

  @override
  State<MyHome> createState() => _MyHomeState();
}

class _MyHomeState extends State<MyHome> {
  String? _room;
  bool _lampOn = true, _doorOpen = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Home3DView(
      house: house,
      // 2. The devices, as they are right now.
      devices: [
        HouseDevice(
          id: 'lamp',
          room: 'living',
          label: _lampOn ? 'Lamp, on' : 'Lamp, off',
          icon: Icons.light,
          tone: _lampOn ? PinTone.active : PinTone.idle,
          look: DeviceLook(on: _lampOn ? 1 : 0, level: _lampOn ? 1 : 0),
        ),
        HouseDevice(
          id: 'door',
          room: 'hall',
          label: _doorOpen ? 'Front door, open' : 'Front door, locked',
          icon: _doorOpen ? Icons.lock_open : Icons.lock,
          tone: _doorOpen ? PinTone.open : PinTone.active,
          look: DeviceLook(open: _doorOpen ? 1 : 0),
        ),
      ],
      // 3. What's picked, and what taps do.
      room: _room,
      onRoom: (room) => setState(() => _room = room.id),
      onDevice: (device) => setState(() {
        if (device.id == 'lamp') _lampOn = !_lampOn;
        if (device.id == 'door') _doorOpen = !_doorOpen;
      }),
      onOutside: () => setState(() => _room = null),
    ),
  );
}
```

For a real lock, ask for more than a tap before opening it. The
[example](example/lib/main.dart) shows a fuller page, with a panel, a flat
plan and a reset button: `cd example`, then `flutter run`.

## Describing the house

Everything is in metres. **x** runs to the right, **y** to the front and **z**
up, from the back left corner of the house at (0, 0, 0):

```
 (0,0) ────────────► x        back
   │  living │ hall
   │         │
   ▼
   y                          front
```

### Rooms and walls

`FloorPlan.fromRooms` takes the rooms and works out the walls: low ones
between neighbours, high ones with windows around the outside, and a railing
round a room with `isOutdoors: true`.

| `RoomPlan.rect` | |
|---|---|
| `id`, `name` | Your id, and the name written on the floor |
| `left`, `back`, `width`, `depth` | Where it is. Neighbours share an edge: a room 5 wide at `left: 0` touches one at `left: 5` |
| `color` | Of its floor, as `0xAARRGGBB` |
| `label` | Where the name goes, if not in the middle |
| `furniture` | A function that returns its furniture |
| `spots` | The places of its devices, by device id |

`doorways` are gaps between two rooms. An `EntranceDoor` is a door to the
outside that swings open with the device `lockId`. `windows: false` leaves
the windows out.

Keep the house in a `final` or `const`, not inside `build`.

For full control over each wall, window and door, use the plain `FloorPlan`
constructor with your own `WallPlan`s and `DoorPlan`s.

### Furniture

Built from boxes and cylinders, in house coordinates:

```dart
List<Prism> livingRoom() => [
  // x0, y0, x1, y1, then from z0 up to z1.
  Prism.box(1.0, 1.2, 4.0, 3.5, 0, 0.012, 0xFFE7F4E2), // a rug
  Prism.box(1.5, 0.1, 3.5, 0.5, 0, 0.47, 0xFFE3C7A6), // a TV unit
  // x, y, radius, then z0 and z1.
  Prism.round(2.5, 2.0, 0.4, 0.012, 0.4, 0xFFFFFFFF), // a round table
  ...plant(0.4, 0.4),
  ...chair(3.6, 2.0, Side.right),
];
```

- **Things may touch but must not overlap**, or one can show through the
  other. That goes for devices too: put a TV at the height of its unit.
- Keep furniture inside its room, about 0.1 m from its edges, where the walls
  are.
- Anything lower than 2 cm is a rug: lamplight falls on it.

## Devices

Make a new list of `HouseDevice`s whenever something changes, from whatever
state management you use. The view glides from the old look to the new one.

| `HouseDevice` | |
|---|---|
| `id`, `room` | Your id, and the id of its room |
| `label` | For screen readers: "Lamp, on" |
| `icon`, `tone` | Its pin: `active`, `idle`, `open`, `warning` or `unavailable` |
| `look` | `DeviceLook(on:, level:, open:)`, each 0 to 1: switched on, a light's brightness, an open lock |
| `spot` | Its place, if its room's `spots` doesn't have it |

A device with no place anywhere still shows, as a plain box at the front of
its room, so a newly paired device never goes missing.

### Places and models

`DeviceSpot(model, x, y, z, faces:, onWall:)` puts the middle of the device's
back at x, y and its foot at z. `faces` is the way it looks: a TV on the back
wall faces `Side.front`. `onWall: true` hides it along with its wall when that
drops out of the way.

| Model | Usual z | | Model | Usual z |
|---|---|---|---|---|
| `doorLock` (comes with its door) | 1 | | `tv` | on its unit |
| `cupboardLock` | 1 | | `airConditioner` | 2 |
| `safe` | 0 | | `speaker`, `purifier`, `fridge` | 0 |
| `camera` | 2 | | `chimney` | 1.5 |
| `postCamera` | 0 | | `sensor` | 1–1.9 |
| `doorPhone` | 1.15 | | `curtains` | 0.6 |
| `pendant` | 1.95 | | `gardenLights` | 0 |
| `tableLamp` | on a table | | `box` | 0 |

### Your own models

Draw a device with a function. Its parts are placed around its back: `u`
along it, `v` out into the room, and z up from its foot.

```dart
List<Prism> robotVacuum(ModelKit kit, DeviceLook look) => [
  kit.round(0, 0, 0.2, 0, 0.1, 0xFFFFFFFF),
  // Grey when off, the accent colour when on.
  kit.round(0, 0, 0.07, 0.1, 0.12, mix(0xFF9B95A1, kit.accent, look.on)),
];

const vacuumSpot = DeviceSpot.custom(robotVacuum, 8.3, 2.3, 0, pinZ: 0.3);
```

For a light, add `lightReach`: how many metres of floor it lights.

## The view

`Home3DView` fills the space it's given and has no background of its own.

| | |
|---|---|
| `house`, `devices`, `theme` | What to draw |
| `room`, `device` | The ids of what's picked; the camera flies there when they change. `null` for both shows the whole house |
| `onRoom`, `onDevice`, `onOutside` | Taps. The view changes nothing by itself: set `room` and `device` in response |
| `flat` | A flat plan, seen from above |
| `resets` | Raise it by one to bring the camera back |
| `highlighted` | The ids of devices to point out, such as those with an alert; the other pins shrink |
| `padding` | What your panels and buttons cover, so the house is framed in the rest |

Drag turns the house, a pinch zooms, and two fingers slide it. Give it a place
that doesn't scroll, since it uses drags itself.

## Colours and font

```dart
const homeTheme = Home3DTheme(
  accent: Color(0xFF810055),
  background: Color(0xFFFAFAFA), // the colour of your page
  labelStyle: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF4A2B45)),
  pins: {PinTone.warning: PinColors(fill: Color(0xFFD32F2F))},
);
```

Room names are in your app's font unless `labelStyle` names one. It's designed
for light pages.

## Testing your page

`package:home_3d/testing.dart` shows what's behind the view, so a widget test
can tap a pin:

```dart
final view = find.byType(Home3DView);
final paint = tester.widget<CustomPaint>(
  find.descendant(of: view, matching: find.byType(CustomPaint)),
);
final scene = (paint.painter! as HousePainter).scene;
final door = scene.devices.firstWhere((d) => d.id == 'door');
final (pin, _) = scene.pinOf(door, scene.projection)!;
await tester.tapAt(tester.getTopLeft(view) + pin);
```

## Sharing the package

It depends on nothing outside its own folder, so copying `home_3d` is enough.
`build` and `.dart_tool` can be left out. To give it a repository of its own,
commit it here first, then run:

```
git subtree split --prefix=home_3d -b home_3d_only
git push <url of the new, empty repository> home_3d_only:main
```

## What's inside

| `lib/src/` | |
|---|---|
| `home_3d_view.dart` | The widget: gestures, flights, animation |
| `floor_plan.dart` | Rooms, walls, doors and places; walls from rooms |
| `house_device.dart`, `device_models.dart` | Devices, and how they're drawn |
| `furniture.dart`, `theme.dart` | Plants and chairs; colours and font |
| `house_painter.dart` | Draws the house, light, names and pins; finds what's under a finger |
| `mesh.dart`, `camera.dart` | Shapes, shading, drawing order; perspective |

Run the tests with `flutter test`.
