import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/app_block_service.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with WidgetsBindingObserver {
  bool _isNotifGranted = false;
  bool _isAccessibilityGranted = false;
  bool _isListenerGranted = false;
  bool _isUsageGranted = false;
  bool _isDeviceAdminGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final notif = await Permission.notification.isGranted;
    final access = await AppBlockService.isAccessibilityEnabled();
    final listener = await AppBlockService.isNotificationListenerEnabled();
    final adminActive = await AppBlockService.isDeviceAdminActive();

    if (mounted) {
      setState(() {
        _isNotifGranted = notif;
        _isAccessibilityGranted = access;
        _isListenerGranted = listener;
        _isDeviceAdminGranted = adminActive;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // We can allow them to continue even if all aren't green (they might deny usage),
    // but a solid focus app needs these 3 for the features requested.

    return Scaffold(
      appBar: AppBar(
        title: const Text('Required Setup', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_rounded, color: Color(0xFF6C63FF), size: 32),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'To block apps and mute notifications across all logins, please grant the following deep system permissions.',
                        style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              
              _PermissionRow(
                title: 'Basic Notifications',
                description: 'To alert you when a schedule begins or ends.',
                icon: Icons.notifications_active_rounded,
                isGranted: _isNotifGranted,
                onTap: () async {
                  final req = await Permission.notification.request();
                  setState(() => _isNotifGranted = req.isGranted);
                },
              ),
              const SizedBox(height: 20),

              _PermissionRow(
                title: 'Accessibility Service',
                description: 'Crucial for detecting and preventing you from opening distracting apps.',
                icon: Icons.accessibility_new_rounded,
                isGranted: _isAccessibilityGranted,
                onTap: () async {
                  await AppBlockService.openAccessibilitySettings();
                },
              ),
              const SizedBox(height: 20),

              _PermissionRow(
                title: 'Notification Listener',
                description: 'Blocks notifications from your selected apps until the focus mode is over.',
                icon: Icons.speaker_notes_off_rounded,
                isGranted: _isListenerGranted,
                onTap: () async {
                  await AppBlockService.openNotificationSettings();
                },
              ),
              const SizedBox(height: 20),

              _PermissionRow(
                title: 'Usage Access (Optional)',
                description: 'Allows tracking screen time so parents and students can review attempts.',
                icon: Icons.data_usage_rounded,
                isGranted: _isUsageGranted,
                onTap: () async {
                  await AppBlockService.openUsageSettings();
                  setState(() => _isUsageGranted = true);
                },
              ),
              const SizedBox(height: 20),

              _PermissionRow(
                title: 'Uninstall Protection (Device Admin)',
                description: 'Prevents this app from being uninstalled without a 4-digit PIN. '
                    'Activate this to lock down parental controls.',
                icon: Icons.admin_panel_settings_rounded,
                isGranted: _isDeviceAdminGranted,
                onTap: () async {
                  await AppBlockService.activateDeviceAdmin();
                  // Re-check after returning
                  Future.delayed(const Duration(seconds: 1), _checkPermissions);
                },
              ),
              const SizedBox(height: 48),

              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: widget.onComplete,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Continue to Login',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isGranted;
  final VoidCallback onTap;

  const _PermissionRow({
    required this.title,
    required this.description,
    required this.icon,
    required this.isGranted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: isGranted ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isGranted ? Colors.green.withOpacity(0.1) : theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isGranted ? Colors.green : theme.colorScheme.onSurfaceVariant,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isGranted)
                const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28)
              else
                FilledButton.tonal(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(0, 36),
                  ),
                  child: const Text('Allow'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
