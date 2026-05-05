import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../main.dart'; // To get UserRoleProvider
import '../providers/settings_provider.dart';
import '../services/app_block_service.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _navigateTo(BuildContext context, String routeName) {
    Navigator.pop(context); // Close the drawer
    
    // If the route is already the current top, don't push it again
    final ModalRoute<dynamic>? currentRoute = ModalRoute.of(context);
    final String? currentRouteName = currentRoute?.settings.name;
    
    if (routeName == '/') {
       Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (currentRouteName != routeName) {
       if (currentRoute?.isFirst == true) {
         Navigator.pushNamed(context, routeName);
       } else {
         Navigator.pushReplacementNamed(context, routeName);
       }
    }
  }

  Future<void> _showChangeCredentialsDialog(BuildContext context, bool isParent) async {
    final settings = context.read<SettingsProvider>();
    final currentId = isParent ? settings.parentId : settings.studentId;
    
    final idController = TextEditingController(text: currentId);
    final pwdController = TextEditingController();

    await showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Change ${isParent ? 'Parent' : 'Student'} Login'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idController,
                decoration: const InputDecoration(labelText: 'New Login ID'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pwdController,
                decoration: const InputDecoration(labelText: 'New Password'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final newId = idController.text.trim();
                final newPwd = pwdController.text.trim();
                if (newId.isNotEmpty && newPwd.isNotEmpty) {
                  if (isParent) {
                    await settings.updateParentCredentials(newId, newPwd);
                  } else {
                    await settings.updateStudentCredentials(newId, newPwd);
                  }
                  if (dContext.mounted) {
                    Navigator.pop(dContext);
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Credentials updated successfully')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showChangeSchedulePinDialog(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final oldPinController = TextEditingController();
    final newPinController = TextEditingController();

    await showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Change Schedule PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldPinController,
                decoration: const InputDecoration(labelText: 'Current PIN'),
                keyboardType: TextInputType.number,
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: newPinController,
                decoration: const InputDecoration(labelText: 'New PIN'),
                keyboardType: TextInputType.number,
                obscureText: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final oldPin = oldPinController.text.trim();
                final newPin = newPinController.text.trim();
                if (oldPin.isNotEmpty && newPin.isNotEmpty) {
                  final success = await settings.changePassword(oldPin, newPin);
                  if (success) {
                    if (dContext.mounted) {
                      Navigator.pop(dContext);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Schedule PIN updated successfully')),
                      );
                    }
                  } else {
                    if (dContext.mounted) {
                      ScaffoldMessenger.of(dContext).showSnackBar(
                        const SnackBar(content: Text('Incorrect current PIN!')),
                      );
                    }
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showSecuritySetupDialog(BuildContext context, bool isParent) {
    final settings = context.read<SettingsProvider>();
    final qController = TextEditingController(
      text: isParent ? settings.parentSecurityQuestion : settings.studentSecurityQuestion,
    );
    final aController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Password Recovery Setup', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Set a secret question. If you forget your password, you can reset it by answering this.',
              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: qController,
              decoration: const InputDecoration(labelText: 'Security Question', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: aController,
              decoration: const InputDecoration(
                labelText: 'Secret Answer',
                border: OutlineInputBorder(),
                helperText: 'Answers are case-insensitive.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (qController.text.trim().isNotEmpty && aController.text.trim().isNotEmpty) {
                if (isParent) {
                  settings.updateParentSecurityQuestion(qController.text, aController.text);
                } else {
                  settings.updateStudentSecurityQuestion(qController.text, aController.text);
                }
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Recovery setup securely saved!')),
                );
              }
            },
            child: const Text('Save Security Setup'),
          ),
        ],
      ),
    );
  }

  void _showUninstallProtectionDialog(BuildContext context) {
    final settings = context.read<SettingsProvider>();
    final currentPin = settings.uninstallPin;
    final isSet = currentPin.isNotEmpty;
    final pinController = TextEditingController();
    final verifyController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isSet ? 'Change / Remove Uninstall PIN' : 'Set Uninstall PIN',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSet
                      ? 'Enter the current PIN to verify, then set a new one. ' 
                        'Or enter current PIN and tap "Remove" to disable protection.'
                      : 'Set a 4-digit PIN. The app will be registered as a Device Admin — '
                        'Android will block uninstall until you remove the PIN inside this app.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                if (isSet) ...[  
                  TextField(
                    controller: verifyController,
                    decoration: const InputDecoration(
                      labelText: 'Current PIN (to verify)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    obscureText: true,
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: pinController,
                  decoration: InputDecoration(
                    labelText: isSet ? 'New PIN (4 digits)' : 'Uninstall PIN (4 digits)',
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            if (isSet)
              TextButton(
                onPressed: () async {
                  // Verify current PIN before removing
                  if (verifyController.text != currentPin) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Incorrect current PIN!')),
                    );
                    return;
                  }
                  // Remove PIN and deactivate device admin
                  await settings.updateUninstallPin('');
                  await AppBlockService.deactivateDeviceAdmin();
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Uninstall protection disabled. App can now be uninstalled.')),
                    );
                  }
                },
                child: const Text('Remove', style: TextStyle(color: Colors.red)),
              ),
            FilledButton(
              onPressed: () async {
                final newPin = pinController.text.trim();
                if (newPin.length != 4) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('PIN must be exactly 4 digits!')),
                  );
                  return;
                }
                // If changing, verify current PIN first
                if (isSet && verifyController.text != currentPin) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Incorrect current PIN!')),
                  );
                  return;
                }
                // Save PIN then activate device admin
                await settings.updateUninstallPin(newPin);
                await AppBlockService.activateDeviceAdmin();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'PIN saved! Please tap "Activate" in the Device Admin prompt to complete protection.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Save & Activate'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isParent = context.watch<UserRoleProvider>().isParent;

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF48C6EF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(
                  Icons.ac_unit_rounded,
                  color: Colors.white,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Freeze Scheduler',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isParent ? 'Parent Mode' : 'Student Mode',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
            title: const Text('Dashboard'),
            onTap: () => _navigateTo(context, '/'),
          ),
          ListTile(
            leading: const Icon(Icons.apps_outlined),
            title: const Text('Apps'),
            onTap: () => _navigateTo(context, '/apps'),
          ),
          ListTile(
            leading: const Icon(Icons.schedule_outlined),
            title: const Text('Schedules'),
            onTap: () => _navigateTo(context, '/schedules'),
          ),
          if (isParent) ...[
            ListTile(
              leading: const Icon(Icons.bar_chart_rounded),
              title: const Text('Blocked Attempts Report'),
              onTap: () => _navigateTo(context, '/reports'),
            ),
            ListTile(
              leading: const Icon(Icons.pie_chart_outline),
              title: const Text('Overall Device Usage'),
              onTap: () => _navigateTo(context, '/device_usage'),
            ),
          ],

          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined),
            title: const Text('Change Login Info'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              _showChangeCredentialsDialog(context, isParent);
            },
          ),
          ListTile(
            leading: const Icon(Icons.password_rounded),
            title: const Text('Change Schedule PIN'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              _showChangeSchedulePinDialog(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.security, color: Color(0xFF6C63FF)),
            title: const Text('Security Recovery Setup'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              _showSecuritySetupDialog(context, isParent);
            },
          ),
          if (isParent)
            ListTile(
              leading: const Icon(Icons.phonelink_erase, color: Colors.redAccent),
              title: const Text('Uninstall Protection'),
              onTap: () {
                Navigator.pop(context); // Close drawer
                _showUninstallProtectionDialog(context);
              },
            ),
          const Divider(),
          Consumer<SettingsProvider>(
            builder: (context, settings, _) {
              final fileName = settings.alertSoundPath != null 
                  ? settings.alertSoundPath!.split('/').last 
                  : 'No sound selected';
              return ListTile(
                leading: const Icon(Icons.music_note),
                title: const Text('Alert Sound'),
                subtitle: Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: TextButton(
                  onPressed: () async {
                    try {
                      final result = await FilePicker.platform.pickFiles(type: FileType.audio);
                      if (result != null && result.files.single.path != null) {
                        await settings.setAlertSoundPath(result.files.single.path!);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Alert sound updated successfully')),
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error picking sound: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Change'),
                ),
              );
            },
          ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.redAccent),
            ),
            onTap: () {
              Navigator.pop(context);
              context.read<UserRoleProvider>().logout();
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
