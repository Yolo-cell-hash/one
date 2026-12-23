import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/models/home_device.dart';
import 'package:godrej_one_sdk/models/trail_device.dart';
import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/screens/epadlock/padlock_screen.dart';
import 'package:godrej_one_sdk/screens/space_detail_screen.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';

const _padlockId = 'epadlock';

/// Every device on the account, under the names the resident gave them,
/// then the paired E-Padlock. Call from `build`: it rebuilds the widget when
/// the list changes.
List<TrailDevice> watchAccountDevices(BuildContext context) {
  final store = context.watch<ProfileStore>();
  final padlock = context.watch<PadlockController>().lock;
  return [
    for (final device in demoTrailDevices)
      if (!store.isRemoved(device.id))
        device.renamed(store.deviceName(device.id)),
    if (padlock != null)
      TrailDevice(
        id: _padlockId,
        name: padlock.name,
        type: 'E-Padlock',
        location: '',
        category: DeviceCategory.locks,
        icon: Icons.lock_rounded,
      ),
  ];
}

/// Opens [device]'s product page on the nearest navigator, or says why it
/// can't: it's offline, or its page isn't built yet.
void openDevicePage(BuildContext context, TrailDevice device) {
  if (device.id == _padlockId) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PadlockScreen()));
    return;
  }
  final home = HomeDevice.demo.where((d) => d.id == device.id).firstOrNull;
  final page = home?.page;
  if (home?.health == DeviceHealth.offline) {
    showElegantToast(context, '${device.name} is offline');
  } else if (page == null) {
    showElegantToast(context, '${device.name} coming soon');
  } else {
    SpaceDetailScreen.open(
      context,
      spaceId: page.spaceId,
      deviceName: page.deviceName,
    );
  }
}
