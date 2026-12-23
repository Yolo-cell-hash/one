import 'package:flutter/material.dart';

import 'package:godrej_one_sdk/screens/add_devices_screen.dart';
import 'package:godrej_one_sdk/service/account_devices.dart';
import 'package:godrej_one_sdk/widgets/action_card.dart';
import 'package:godrej_one_sdk/widgets/device_catalog_page.dart';
import 'package:godrej_one_sdk/widgets/tab_navigator.dart';

/// The "Devices" tab: every device on the account, searchable and
/// filterable. Tapping one opens its product page inside the tab.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabNavigator(tabId: 'devices', root: _DevicesPage());
  }
}

class _DevicesPage extends StatelessWidget {
  const _DevicesPage();

  @override
  Widget build(BuildContext context) {
    return DeviceCatalogPage(
      title: 'Devices',
      devices: watchAccountDevices(context),
      onDeviceTap: openDevicePage,
      footer: BrandPillButton(
        label: 'Add Device',
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AddDevicesPage())),
      ),
    );
  }
}
