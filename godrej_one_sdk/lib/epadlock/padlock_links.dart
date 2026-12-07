import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import 'package:godrej_one_sdk/epadlock/ble_padlock_link.dart';
import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/epadlock/padlock_link.dart';
import 'package:godrej_one_sdk/epadlock/simulated_padlock_link.dart';

/// The app's one Bluetooth stack. Created on first use, so screens that
/// never touch Bluetooth never start it.
final FlutterReactiveBle padlockBle = FlutterReactiveBle();

/// The link for [lock]: Bluetooth for real hardware, a software padlock
/// (with self-driving enrollment touches) for the demo one.
PadlockLink padlockLinkFor(PairedPadlock lock) => lock.simulated
    ? SimulatedPadlockLink(autoTouch: true)
    : BlePadlockLink(ble: padlockBle, deviceId: lock.deviceId);
