import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../main.dart';

import '../providers/app_block_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../services/app_block_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _accessibilityEnabled = false;
  bool _deviceAdminActive = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _checkStatuses();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SettingsProvider>().loadSettings();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkStatuses() async {
    final enabled = await AppBlockService.isAccessibilityEnabled();
    final adminActive = await AppBlockService.isDeviceAdminActive();
    if (mounted) setState(() {
      _accessibilityEnabled = enabled;
      _deviceAdminActive = adminActive;
    });
  }

  // Keep old name for Settings screen compatibility
  Future<void> _checkAccessibility() => _checkStatuses();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blockProvider = context.watch<AppBlockProvider>();
    final scheduleProvider = context.watch<ScheduleProvider>();
    final activeSchedules = scheduleProvider.activeSchedules;
    final isActive = activeSchedules.isNotEmpty;
    final isParent = context.watch<UserRoleProvider>().isParent;

    return Scaffold(
      drawer: const AppDrawer(),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (context) => IconButton(
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            icon: const Icon(Icons.menu),
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6C63FF), Color(0xFF48C6EF)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.ac_unit_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Freeze Scheduler',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              isActive
                                  ? 'Focus mode active'
                                  : 'No active freeze',
                              style: TextStyle(
                                color: isActive
                                    ? const Color(0xFF6C63FF)
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/settings'),
                          icon: Icon(
                            Icons.settings_outlined,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Device Admin Protection warning banner
            if (!_deviceAdminActive && context.watch<SettingsProvider>().uninstallPin.isNotEmpty)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.admin_panel_settings_rounded,
                          color: Colors.redAccent, size: 22),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Uninstall protection is OFF. Re-activate Device Admin to prevent uninstallation.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await AppBlockService.activateDeviceAdmin();
                          Future.delayed(
                            const Duration(seconds: 2), _checkStatuses);
                        },
                        child: const Text('Re-Activate',
                            style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Accessibility service not enabled. App blocking won\'t work.',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await AppBlockService.openAccessibilitySettings();
                        },
                        child: const Text(
                          'Enable',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Status hero
            SliverToBoxAdapter(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final glow = isActive
                      ? _pulseController.value * 0.15 + 0.05
                      : 0.0;
                  return Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isActive
                            ? [const Color(0xFF6C63FF), const Color(0xFF48C6EF)]
                            : [
                                theme.colorScheme.surfaceContainerHighest,
                                theme.colorScheme.surfaceContainerHigh,
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        if (isActive)
                          BoxShadow(
                            color: const Color(0xFF6C63FF).withOpacity(glow),
                            blurRadius: 30,
                            spreadRadius: 2,
                          ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isActive
                              ? Icons.lock_rounded
                              : Icons.lock_open_rounded,
                          color: isActive
                              ? Colors.white
                              : theme.colorScheme.onSurfaceVariant,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isActive ? 'FOCUS MODE ON' : 'NOT ACTIVE',
                          style: TextStyle(
                            color: isActive
                                ? Colors.white
                                : theme.colorScheme.onSurfaceVariant,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(height: 6),
                          Text(
                            activeSchedules.map((s) => s.name).join(", "),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

            // Stats grid
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Blocked Apps',
                        value: '${blockProvider.blockedCount}',
                        icon: Icons.block,
                        gradientColors: const [
                          Color(0xFFE44D26),
                          Color(0xFFFF8C42),
                        ],
                        onTap: () => Navigator.pushNamed(context, '/apps'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Schedules',
                        value: '${scheduleProvider.enabledCount}',
                        icon: Icons.schedule,
                        gradientColors: const [
                          Color(0xFF6C63FF),
                          Color(0xFF48C6EF),
                        ],
                        onTap: () => Navigator.pushNamed(context, '/schedules'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

}


