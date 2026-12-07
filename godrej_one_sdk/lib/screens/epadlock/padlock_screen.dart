import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/epadlock/padlock_controller.dart';
import 'package:godrej_one_sdk/epadlock/padlock_protocol.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/action_card.dart';
import 'package:godrej_one_sdk/widgets/app_dialogs.dart';
import 'package:godrej_one_sdk/widgets/hold_to_unlock.dart';
import 'package:godrej_one_sdk/widgets/profile_widgets.dart';

const _brand = Color(0xFF810055);
const _grey = Color(0xFF8A8A8A);
const _green = Color(0xFF2FC52F);
const _amber = Color(0xFFE99A07);
const _red = Color(0xFFFF3B30);

const _text = TextStyle(
  fontFamily: 'GEG',
  package: 'godrej_one_sdk',
  color: _brand,
);

/// The paired E-Padlock: connection and shackle state, hold-to-unlock, its
/// fingerprints, and what it has reported.
///
/// Connects when opened and lets go when closed, so the lock goes back to
/// advertising (and its battery isn't kept busy) when the app isn't on it.
class PadlockScreen extends StatefulWidget {
  const PadlockScreen({super.key});

  @override
  State<PadlockScreen> createState() => _PadlockScreenState();
}

class _PadlockScreenState extends State<PadlockScreen> {
  late final PadlockController _padlock = context.read<PadlockController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_padlock.lock != null && _padlock.status == PadlockStatus.offline) {
        _connect();
      }
    });
  }

  @override
  void dispose() {
    if (_padlock.enrollment == null || _padlock.enrollment!.finished) {
      _padlock.disconnect();
    }
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() action, {String? done}) async {
    try {
      await action();
      if (done != null && mounted) showElegantToast(context, done);
    } on PadlockException catch (error) {
      if (mounted) showElegantToast(context, error.message);
    }
  }

  Future<void> _connect() => _guard(_padlock.connect);

  Future<void> _addAdmin() async {
    _showEnrollSheet();
    await _guard(_padlock.enrollAdmin);
  }

  Future<void> _addUser() async {
    final name = await showAppDialog<String>(
      context,
      const TextInputCard(
        title: 'Add a fingerprint',
        label: 'Whose fingerprint?',
        confirmLabel: 'Next',
        emptyError: 'Enter a name',
      ),
    );
    if (name == null || !mounted) return;
    _showEnrollSheet();
    await _guard(() => _padlock.enrollUser(name));
  }

  void _showEnrollSheet() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: _padlock,
        child: const _EnrollSheet(),
      ),
    ).whenComplete(_padlock.clearEnrollment);
  }

  Future<void> _removeUser(int slot, String name) async {
    final ok = await showAppDialog<bool>(
      context,
      ConfirmCard(
        icon: Icons.fingerprint_rounded,
        title: 'Remove $name?',
        message: "$name's fingerprint will no longer open the padlock.",
        confirmLabel: 'Remove',
      ),
    );
    if (ok != true) return;
    await _guard(
      () => _padlock.deleteUser(slot),
      done: "$name's fingerprint removed",
    );
  }

  Future<void> _removeAllUsers() async {
    final ok = await showAppDialog<bool>(
      context,
      const ConfirmCard(
        icon: Icons.warning_rounded,
        title: 'Remove all users?',
        message:
            'Every user fingerprint will be erased from the padlock. The '
            "admin fingerprint stays. This can't be undone.",
        confirmLabel: 'Remove all',
        destructive: true,
      ),
    );
    if (ok != true) return;
    await _guard(
      _padlock.deleteAllUsers,
      done: 'All user fingerprints removed',
    );
  }

  Future<void> _removeAdmin() async {
    final ok = await showAppDialog<bool>(
      context,
      const ConfirmCard(
        icon: Icons.warning_rounded,
        title: 'Remove the admin fingerprint?',
        message:
            'Without an admin fingerprint, ANY finger opens the padlock, '
            'until a new admin is added.',
        confirmLabel: 'Remove',
        destructive: true,
      ),
    );
    if (ok != true) return;
    await _guard(_padlock.deleteAdmin, done: 'Admin fingerprint removed');
  }

  Future<void> _forget() async {
    final name = _padlock.lock?.name ?? 'the padlock';
    final ok = await showAppDialog<bool>(
      context,
      ConfirmCard(
        icon: Icons.link_off_rounded,
        title: 'Forget $name?',
        message:
            'This phone will stop controlling $name. Its fingerprints stay '
            'on the padlock.',
        confirmLabel: 'Forget',
      ),
    );
    if (ok != true || !mounted) return;
    await _padlock.forget();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final padlock = context.watch<PadlockController>();
    final lock = padlock.lock;
    if (lock == null) {
      return const ProfileSubpage(title: 'E-Padlock', body: SizedBox.expand());
    }
    final ready = padlock.isReady;

    return ProfileSubpage(
      title: lock.name,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
        children: [
          _StatusCard(padlock: padlock, onConnect: _connect),
          if (ready && !padlock.adminEnrolled) ...[
            const SizedBox(height: 14),
            _NoAdminCard(onAdd: _addAdmin),
          ],
          const SizedBox(height: 18),
          IgnorePointer(
            ignoring: !ready || padlock.busy != null,
            child: AnimatedOpacity(
              opacity: ready ? 1 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: HoldToUnlock(
                target: 'padlock',
                onUnlocked: () => _guard(_padlock.unlock),
              ),
            ),
          ),
          const SizedBox(height: 26),
          _SectionTitle(
            'Fingerprints',
            trailing:
                '${padlock.users.length + (padlock.adminEnrolled ? 1 : 0)} saved',
          ),
          const SizedBox(height: 10),
          _FingerprintsCard(
            padlock: padlock,
            enabled: ready && padlock.busy == null,
            onAddAdmin: _addAdmin,
            onRemoveAdmin: _removeAdmin,
            onAddUser: _addUser,
            onRemoveUser: _removeUser,
            onRemoveAll: _removeAllUsers,
          ),
          const SizedBox(height: 26),
          const _SectionTitle('Activity'),
          const SizedBox(height: 10),
          _ActivityCard(log: padlock.log),
          const SizedBox(height: 26),
          Center(
            child: TextButton.icon(
              onPressed: _forget,
              icon: const Icon(Icons.link_off_rounded, color: _red, size: 18),
              label: Text(
                'Forget this padlock',
                style: _text.copyWith(color: _red, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: _text.copyWith(fontSize: 16)),
        const Spacer(),
        if (trailing != null)
          Text(trailing!, style: _text.copyWith(fontSize: 12, color: _grey)),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.padlock, required this.onConnect});

  final PadlockController padlock;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final lock = padlock.lock!;
    final (statusText, statusColor) = switch (padlock.status) {
      PadlockStatus.ready => ('Connected', _green),
      PadlockStatus.connecting => ('Connecting…', _amber),
      PadlockStatus.offline => ('Not connected', _grey),
    };
    final shackle = switch (padlock.shackle) {
      ShackleState.locked => 'Locked',
      ShackleState.unlocked => 'Unlocked',
      ShackleState.unknown => null,
    };
    return SoftCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: _brand.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                padlock.shackle == ShackleState.unlocked
                    ? Icons.lock_open_rounded
                    : Icons.lock_rounded,
                color: _brand,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shackle ?? lock.name,
                    style: _text.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$statusText · ${lock.model}'
                        '${lock.simulated ? ' (demo)' : ''}',
                        style: _text.copyWith(fontSize: 12, color: _grey),
                      ),
                    ],
                  ),
                  if (padlock.busy != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${padlock.busy}…',
                      style: _text.copyWith(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            if (padlock.status == PadlockStatus.offline)
              BrandPillButton(
                label: 'Connect',
                fontSize: 14,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                onTap: onConnect,
              )
            else if (padlock.status == PadlockStatus.connecting)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
              ),
          ],
        ),
      ),
    );
  }
}

/// Without an admin fingerprint the firmware opens for any finger.
class _NoAdminCard extends StatelessWidget {
  const _NoAdminCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _amber, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_rounded, color: _amber, size: 20),
              const SizedBox(width: 8),
              Text(
                'No admin fingerprint yet',
                style: _text.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Until one is added, any finger can open this padlock. Add '
            'yours to secure it.',
            style: _text.copyWith(fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 12),
          BrandPillButton(
            label: 'Add admin fingerprint',
            fontSize: 14,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}

class _FingerprintsCard extends StatelessWidget {
  const _FingerprintsCard({
    required this.padlock,
    required this.enabled,
    required this.onAddAdmin,
    required this.onRemoveAdmin,
    required this.onAddUser,
    required this.onRemoveUser,
    required this.onRemoveAll,
  });

  final PadlockController padlock;
  final bool enabled;
  final VoidCallback onAddAdmin;
  final VoidCallback onRemoveAdmin;
  final VoidCallback onAddUser;
  final void Function(int slot, String name) onRemoveUser;
  final VoidCallback onRemoveAll;

  @override
  Widget build(BuildContext context) {
    final users = padlock.users.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    const divider = Divider(height: 1, color: Color(0xFFE3E3E3));

    return SoftCard(
      child: IgnorePointer(
        ignoring: !enabled,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.55,
          duration: const Duration(milliseconds: 200),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              children: [
                _FingerprintRow(
                  icon: Icons.admin_panel_settings_rounded,
                  title: 'Admin',
                  subtitle: padlock.adminEnrolled
                      ? 'Slot $adminSlot'
                      : 'Not added',
                  action: padlock.adminEnrolled
                      ? _RowAction.remove(onRemoveAdmin)
                      : _RowAction.add(onAddAdmin),
                ),
                for (final user in users) ...[
                  divider,
                  _FingerprintRow(
                    icon: Icons.fingerprint_rounded,
                    title: user.value,
                    subtitle: 'Slot ${user.key}',
                    action: _RowAction.remove(
                      () => onRemoveUser(user.key, user.value),
                    ),
                  ),
                ],
                divider,
                ListTile(
                  leading: const Icon(Icons.add_rounded, color: _brand),
                  title: Text(
                    'Add a user fingerprint',
                    style: _text.copyWith(fontSize: 15),
                  ),
                  onTap: onAddUser,
                ),
                if (users.isNotEmpty) ...[
                  divider,
                  ListTile(
                    leading: const Icon(
                      Icons.delete_sweep_rounded,
                      color: _red,
                    ),
                    title: Text(
                      'Remove all users',
                      style: _text.copyWith(fontSize: 15, color: _red),
                    ),
                    onTap: onRemoveAll,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowAction {
  const _RowAction.add(this.onTap) : remove = false;
  const _RowAction.remove(this.onTap) : remove = true;
  final VoidCallback onTap;
  final bool remove;
}

class _FingerprintRow extends StatelessWidget {
  const _FingerprintRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final _RowAction action;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: _brand),
      title: Text(title, style: _text.copyWith(fontSize: 15)),
      subtitle: Text(
        subtitle,
        style: _text.copyWith(fontSize: 12, color: _grey),
      ),
      trailing: action.remove
          ? IconButton(
              tooltip: 'Remove',
              onPressed: action.onTap,
              icon: const Icon(Icons.remove_circle_outline, color: _red),
            )
          : TextButton(
              onPressed: action.onTap,
              child: Text('Add', style: _text.copyWith(fontSize: 15)),
            ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.log});

  final List<PadlockLogEntry> log;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: log.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'What the padlock reports while connected shows up here.',
                  style: _text.copyWith(fontSize: 13, color: _grey),
                ),
              )
            : Column(
                children: [
                  for (final entry in log.take(12))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Icon(
                            switch (entry.kind) {
                              PadlockLogKind.unlocked =>
                                Icons.lock_open_rounded,
                              PadlockLogKind.locked => Icons.lock_rounded,
                              PadlockLogKind.rejected => Icons.block_rounded,
                              PadlockLogKind.fingerprint =>
                                Icons.fingerprint_rounded,
                              PadlockLogKind.info => Icons.info_outline,
                            },
                            size: 18,
                            color: entry.kind == PadlockLogKind.rejected
                                ? _red
                                : _brand,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.text,
                              style: _text.copyWith(fontSize: 14),
                            ),
                          ),
                          Text(
                            TimeOfDay.fromDateTime(entry.time).format(context),
                            style: _text.copyWith(fontSize: 12, color: _grey),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// The three-touch enrollment, live.
class _EnrollSheet extends StatelessWidget {
  const _EnrollSheet();

  @override
  Widget build(BuildContext context) {
    final enrollment = context.watch<PadlockController>().enrollment;
    final touches = enrollment?.touches ?? 0;
    final phase = enrollment?.phase ?? EnrollPhase.starting;
    final who = enrollment == null
        ? ''
        : enrollment.admin
        ? 'your admin'
        : "${enrollment.label}'s";

    final (title, message) = switch (phase) {
      EnrollPhase.starting => ('Waking the sensor…', 'Just a moment.'),
      EnrollPhase.touching => (
        'Touch the sensor',
        'Place $who finger on the padlock’s sensor, lift it, and repeat '
            '— ${enrollTouches - touches} more '
            '${enrollTouches - touches == 1 ? 'time' : 'times'}.',
      ),
      EnrollPhase.succeeded => (
        'Fingerprint added',
        'It now opens the padlock.',
      ),
      EnrollPhase.failed => (
        'Not added',
        enrollment?.error ?? "The fingerprint wasn't saved.",
      ),
    };
    final color = switch (phase) {
      EnrollPhase.succeeded => _green,
      EnrollPhase.failed => _red,
      _ => _brand,
    };

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              phase == EnrollPhase.failed
                  ? Icons.error_outline_rounded
                  : phase == EnrollPhase.succeeded
                  ? Icons.check_circle_rounded
                  : Icons.fingerprint_rounded,
              size: 56,
              color: color,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: _text.copyWith(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _text.copyWith(fontSize: 14, height: 1.45),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                for (var i = 0; i < enrollTouches; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 34,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i < touches || phase == EnrollPhase.succeeded
                          ? color
                          : const Color(0xFFDADADA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (enrollment?.finished ?? false)
              BrandPillButton(
                label: 'Done',
                onTap: () => Navigator.of(context).pop(),
              )
            else
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Hide',
                  style: _text.copyWith(fontSize: 14, color: _grey),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
