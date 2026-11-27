import 'package:flutter/material.dart';
import '../core/notifications.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool enabled = NotificationService.instance.enabled;
  int reminder = NotificationService.instance.defaultMinutesBefore;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Notifications', style: Theme.of(context).textTheme.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Local reminders'),
          subtitle: const Text('Schedule deadline alerts on this device'),
          value: enabled,
          onChanged: (value) async {
            setState(() => enabled = value);
            await NotificationService.instance.setEnabled(value);
          },
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: reminder,
          decoration: const InputDecoration(
            labelText: 'Default reminder for new tasks',
          ),
          items: const [
            DropdownMenuItem(value: 0, child: Text('Off')),
            DropdownMenuItem(value: 15, child: Text('15 minutes before')),
            DropdownMenuItem(value: 30, child: Text('30 minutes before')),
            DropdownMenuItem(value: 60, child: Text('1 hour before')),
            DropdownMenuItem(value: 1440, child: Text('1 day before')),
            DropdownMenuItem(value: 2880, child: Text('2 days before')),
          ],
          onChanged: (value) async {
            if (value == null) return;
            setState(() => reminder = value);
            await NotificationService.instance.setDefaultMinutesBefore(value);
          },
        ),
        const SizedBox(height: 12),
        const Text(
          'Disabling local reminders cancels currently scheduled notifications on this device. Re-enabling applies to reminders scheduled from now on. Remote push notifications are not configured in this development version.',
        ),
      ],
    ),
  );
}
