import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import 'package:godrej_one_sdk/epadlock/padlock_link.dart';
import 'package:godrej_one_sdk/epadlock/padlock_protocol.dart';

/// The command characteristic's UUIDs, from the firmware's GATT
/// configuration. Until the firmware team shares them they're found at
/// runtime: the one custom characteristic that can be both written and
/// notified. Fill them in to skip that search and make it exact.
const Uuid? padlockServiceUuid = null;
const Uuid? padlockCommandUuid = null;

/// [PadlockLink] over Bluetooth LE, via flutter_reactive_ble.
class BlePadlockLink implements PadlockLink {
  BlePadlockLink({required this.ble, required this.deviceId});

  final FlutterReactiveBle ble;
  final String deviceId;

  final _messages = StreamController<String>.broadcast();
  final _states = StreamController<PadlockLinkState>.broadcast();

  StreamSubscription<ConnectionStateUpdate>? _connection;
  StreamSubscription<List<int>>? _notifications;
  Characteristic? _command;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Stream<PadlockLinkState> get states => _states.stream;

  @override
  Future<void> connect() async {
    await disconnect();
    _states.add(PadlockLinkState.connecting);
    final ready = Completer<void>();

    _connection = ble
        .connectToDevice(
          id: deviceId,
          connectionTimeout: const Duration(seconds: 12),
        )
        .listen(
          (update) async {
            switch (update.connectionState) {
              case DeviceConnectionState.connected:
                try {
                  await _prepare();
                  _states.add(PadlockLinkState.connected);
                  if (!ready.isCompleted) ready.complete();
                } catch (error) {
                  if (!ready.isCompleted) ready.completeError(error);
                }
              case DeviceConnectionState.disconnected:
                _command = null;
                _states.add(PadlockLinkState.disconnected);
                if (!ready.isCompleted) {
                  ready.completeError(
                    const PadlockLinkException("Couldn't reach the padlock"),
                  );
                }
              case DeviceConnectionState.connecting:
              case DeviceConnectionState.disconnecting:
                break;
            }
          },
          onError: (Object error) {
            _command = null;
            _states.add(PadlockLinkState.disconnected);
            if (!ready.isCompleted) {
              ready.completeError(
                const PadlockLinkException("Couldn't reach the padlock"),
              );
            }
          },
        );

    try {
      await ready.future;
    } catch (_) {
      await disconnect();
      rethrow;
    }
  }

  /// Raises the MTU, finds the command characteristic and subscribes to it.
  Future<void> _prepare() async {
    // The firmware's replies run to 25 bytes ("error_unauthorized_access");
    // at the default MTU of 23 only 20 fit, and the lock silently drops the
    // rest. iOS picks its own MTU (185) and ignores the request.
    try {
      await ble.requestMtu(deviceId: deviceId, mtu: 247);
    } catch (error) {
      debugPrint('E-Padlock: MTU request failed ($error)');
    }

    final services = await ble.getDiscoveredServices(deviceId);
    final command = _findCommand(services);
    if (command == null) {
      throw const PadlockLinkException(
        "This doesn't look like a Godrej E-Padlock",
      );
    }
    _command = command;
    await _notifications?.cancel();
    _notifications = command.subscribe().listen(
      (bytes) {
        final end = bytes.indexOf(0);
        _messages.add(latin1.decode(end < 0 ? bytes : bytes.sublist(0, end)));
      },
      onError: (Object error) =>
          debugPrint('E-Padlock: notifications stopped ($error)'),
    );
  }

  static Characteristic? _findCommand(List<Service> services) {
    bool writable(Characteristic c) =>
        c.isWritableWithResponse || c.isWritableWithoutResponse;
    bool notifies(Characteristic c) => c.isNotifiable || c.isIndicatable;

    if (padlockCommandUuid != null) {
      for (final service in services) {
        if (padlockServiceUuid != null && service.id != padlockServiceUuid) {
          continue;
        }
        for (final c in service.characteristics) {
          if (c.id == padlockCommandUuid) return c;
        }
      }
      return null;
    }
    // Custom services have full 128-bit UUIDs; the standard ones (Generic
    // Access, Device Information…) are 16-bit SIG UUIDs.
    for (final service in services) {
      if (service.id.data.length != 16) continue;
      for (final c in service.characteristics) {
        if (writable(c) && notifies(c)) return c;
      }
    }
    return null;
  }

  @override
  Future<void> send(String command) async {
    final characteristic = _command;
    if (characteristic == null) {
      throw const PadlockLinkException('The padlock is not connected');
    }
    if (command.length > PadlockCommand.maxLength) {
      throw ArgumentError.value(command, 'command', 'too long for the lock');
    }
    // Prefer a write without response when the lock allows it: on several
    // error paths the firmware returns before acknowledging a write, which
    // would otherwise stall the link for the 30-second ATT timeout. The
    // reply always comes as a notification either way.
    final withResponse = !characteristic.isWritableWithoutResponse;
    final write = characteristic.write(
      latin1.encode(command),
      withResponse: withResponse,
    );
    if (!withResponse) {
      await write;
      return;
    }
    await write.timeout(
      const Duration(seconds: 5),
      onTimeout: () => debugPrint('E-Padlock: no write ack for "$command"'),
    );
  }

  @override
  Future<void> disconnect() async {
    await _notifications?.cancel();
    _notifications = null;
    // Cancelling the connection stream is how flutter_reactive_ble
    // disconnects.
    await _connection?.cancel();
    _connection = null;
    if (_command != null) {
      _command = null;
      _states.add(PadlockLinkState.disconnected);
    }
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _messages.close();
    await _states.close();
  }
}
