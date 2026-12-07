import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/epadlock/padlock_links.dart';
import 'package:godrej_one_sdk/epadlock/padlock_protocol.dart';
import 'package:godrej_one_sdk/screens/epadlock/padlock_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/action_card.dart';
import 'package:godrej_one_sdk/widgets/profile_widgets.dart';

const _brand = Color(0xFF810055);

const _text = TextStyle(
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
  color: _brand,
);

/// Finds Godrej E-Padlocks nearby and pairs with the one tapped.
class PadlockScanScreen extends StatefulWidget {
  const PadlockScanScreen({super.key});

  @override
  State<PadlockScanScreen> createState() => _PadlockScanScreenState();
}

enum _Blocker { none, permission, bluetoothOff, locationOff, unsupported }

class _PadlockScanScreenState extends State<PadlockScanScreen> {
  final _found = <String, ({DiscoveredDevice device, String model})>{};
  StreamSubscription<DiscoveredDevice>? _scan;
  StreamSubscription<BleStatus>? _status;
  Timer? _stopTimer;
  bool _scanning = false;
  _Blocker _blocker = _Blocker.none;
  String? _pairingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _stopScan();
    _status?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (!await _permissionsGranted()) {
      if (mounted) setState(() => _blocker = _Blocker.permission);
      return;
    }
    await _status?.cancel();
    _status = padlockBle.statusStream.listen((status) {
      final blocker = switch (status) {
        BleStatus.ready => _Blocker.none,
        BleStatus.poweredOff => _Blocker.bluetoothOff,
        BleStatus.locationServicesDisabled => _Blocker.locationOff,
        BleStatus.unauthorized => _Blocker.permission,
        BleStatus.unsupported => _Blocker.unsupported,
        BleStatus.unknown => _blocker,
      };
      if (!mounted) return;
      if (status == BleStatus.unauthorized && Platform.isAndroid) {
        unawaited(_askLocation());
      }
      setState(() => _blocker = blocker);
      if (blocker == _Blocker.none && !_scanning) _startScan();
      if (blocker != _Blocker.none) _stopScan();
    });
  }

  /// Android asks at run time for the Bluetooth permissions (Android 12+);
  /// iOS asks by itself the first time Bluetooth is used.
  Future<bool> _permissionsGranted() async {
    if (!Platform.isAndroid) return true;
    final results = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    return results.values.every((s) => s.isGranted);
  }

  /// Android 11 and earlier scan under the location permission instead: the
  /// Bluetooth stack reports "unauthorized" until it's granted.
  bool _askedLocation = false;

  Future<void> _askLocation() async {
    if (_askedLocation) return;
    _askedLocation = true;
    if ((await Permission.locationWhenInUse.request()).isGranted) {
      await _start();
    }
  }

  void _startScan() {
    _stopScan();
    setState(() {
      _found.clear();
      _scanning = true;
    });
    _scan = padlockBle
        .scanForDevices(
          withServices: const [],
          scanMode: ScanMode.lowLatency,
          requireLocationServicesEnabled: false,
        )
        .listen(
          (device) {
            final model = PadlockAdvertisement.modelTag(
              device.manufacturerData,
            );
            if (model == null || !mounted) return;
            setState(() => _found[device.id] = (device: device, model: model));
          },
          onError: (Object error) {
            debugPrint('E-Padlock scan failed: $error');
            _stopScan();
          },
        );
    // The lock advertises every 1.25 s; 20 s finds anything in range.
    _stopTimer = Timer(const Duration(seconds: 20), _stopScan);
  }

  void _stopScan() {
    _stopTimer?.cancel();
    _scan?.cancel();
    _scan = null;
    if (mounted && _scanning) setState(() => _scanning = false);
  }

  Future<void> _pair(PairedPadlock lock) async {
    if (_pairingId != null) return;
    _stopScan();
    setState(() => _pairingId = lock.deviceId);
    final padlock = context.read<PadlockController>();
    try {
      await padlock.pair(lock);
      if (!mounted) return;
      showElegantToast(context, '${lock.name} paired');
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const PadlockScreen()),
      );
    } catch (error) {
      if (!mounted) return;
      showElegantToast(context, error.toString());
      setState(() => _pairingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locks = _found.values.toList()
      ..sort((a, b) => b.device.rssi.compareTo(a.device.rssi));

    return ProfileSubpage(
      title: 'Add E-Padlock',
      action: _blocker == _Blocker.none && !_scanning
          ? BrandPillButton(label: 'Scan again', onTap: _startScan)
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
        children: [
          Text(
            'Keep the padlock close to your phone. Wake it by touching the '
            'fingerprint sensor if it isn’t found.',
            style: _text.copyWith(fontSize: 13.5, height: 1.5),
          ),
          const SizedBox(height: 22),
          if (_blocker != _Blocker.none)
            _BlockerCard(blocker: _blocker, onRetry: _start)
          else ...[
            if (_scanning)
              Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _brand,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Looking for padlocks…', style: _text),
                ],
              )
            else if (locks.isEmpty)
              Text('No padlocks found.', style: _text),
            const SizedBox(height: 16),
            for (final found in locks) ...[
              _FoundLock(
                name: found.device.name.isEmpty
                    ? 'Godrej E-Padlock'
                    : found.device.name,
                model: found.model,
                rssi: found.device.rssi,
                pairing: _pairingId == found.device.id,
                onTap: () => _pair(
                  PairedPadlock(
                    deviceId: found.device.id,
                    name: 'E-Padlock',
                    model: found.model,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          // No hardware to hand? A software padlock that behaves like the
          // real firmware, for development builds only.
          if (kDebugMode) ...[
            const SizedBox(height: 18),
            Center(
              child: TextButton(
                onPressed: () => _pair(
                  const PairedPadlock(
                    deviceId: 'demo-padlock',
                    name: 'Demo E-Padlock',
                    model: 'EPL0001',
                    simulated: true,
                  ),
                ),
                child: Text(
                  'Try a demo padlock',
                  style: _text.copyWith(
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FoundLock extends StatelessWidget {
  const _FoundLock({
    required this.name,
    required this.model,
    required this.rssi,
    required this.pairing,
    required this.onTap,
  });

  final String name;
  final String model;
  final int rssi;
  final bool pairing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bars = rssi > -60
        ? Icons.signal_cellular_alt
        : rssi > -75
        ? Icons.signal_cellular_alt_2_bar
        : Icons.signal_cellular_alt_1_bar;
    return SoftCard(
      child: InkWell(
        onTap: pairing ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.lock_rounded, color: _brand, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: _text.copyWith(fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      model,
                      style: _text.copyWith(
                        fontSize: 12,
                        color: const Color(0xFF8A8A8A),
                      ),
                    ),
                  ],
                ),
              ),
              if (pairing)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _brand,
                  ),
                )
              else ...[
                Icon(bars, color: const Color(0xFF8A8A8A), size: 18),
                const SizedBox(width: 10),
                Text('Pair', style: _text.copyWith(fontSize: 15)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BlockerCard extends StatelessWidget {
  const _BlockerCard({required this.blocker, required this.onRetry});

  final _Blocker blocker;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, message, button) = switch (blocker) {
      _Blocker.permission => (
        Icons.bluetooth_disabled_rounded,
        'Allow Godrej ONE to find and connect to nearby devices to pair '
            'your padlock.',
        'Open settings',
      ),
      _Blocker.bluetoothOff => (
        Icons.bluetooth_disabled_rounded,
        'Turn on Bluetooth to find your padlock.',
        'Try again',
      ),
      _Blocker.locationOff => (
        Icons.location_off_rounded,
        'Turn on Location: this version of Android needs it to find '
            'Bluetooth devices.',
        'Try again',
      ),
      _Blocker.unsupported => (
        Icons.error_outline_rounded,
        "This phone doesn't support Bluetooth LE, which the padlock uses.",
        null,
      ),
      _Blocker.none => (Icons.check, '', null),
    };
    return SoftCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, color: _brand, size: 30),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _text.copyWith(fontSize: 14, height: 1.45),
            ),
            if (button != null) ...[
              const SizedBox(height: 14),
              BrandPillButton(
                label: button,
                onTap: blocker == _Blocker.permission
                    ? () => openAppSettings()
                    : onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
