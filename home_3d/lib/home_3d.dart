/// An interactive 3D home: rooms and smart devices to turn, zoom and tap.
///
/// Describe the house with a [FloorPlan], hand it and the current devices to
/// a [Home3DView], and act on its taps. See the README to get started.
library;

export 'src/camera.dart' show Bounds, Point3;
export 'src/device_models.dart' show DeviceLook, ModelKit;
export 'src/floor_plan.dart';
export 'src/furniture.dart';
export 'src/home_3d_view.dart';
export 'src/house_device.dart' show HouseDevice, PinTone;
export 'src/mesh.dart' show Prism, mix;
export 'src/theme.dart';
