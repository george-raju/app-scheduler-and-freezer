import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/app_block_service.dart';
import '../providers/app_block_provider.dart';
import '../models/app_info_model.dart';
import '../widgets/app_drawer.dart';

class DeviceUsageScreen extends StatefulWidget {
  const DeviceUsageScreen({super.key});

  @override
  State<DeviceUsageScreen> createState() => _DeviceUsageScreenState();
}

class _DeviceUsageScreenState extends State<DeviceUsageScreen> {
  bool _isLoading = true;
  bool _needsPermission = false;
  List<MapEntry<AppInfoModel, int>> _resolvedStats = [];
  int _totalUsageMs = 0;

  @override
  void initState() {
    super.initState();
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    setState(() {
      _isLoading = true;
      _needsPermission = false;
    });

    final now = DateTime.now();
    final daysSinceMonday = now.weekday - 1;
    final startOfThisWeek = DateTime(now.year, now.month, now.day).subtract(Duration(days: daysSinceMonday));
    final startTimeMs = startOfThisWeek.millisecondsSinceEpoch;

    final usageMap = await AppBlockService.getWeeklyUsage(startTime: startTimeMs);
    if (usageMap.isEmpty) {
      // Could be empty because no apps used or no permission.
      // We will assume no permission for UX to prompt user just in case.
      setState(() {
        _isLoading = false;
        _needsPermission = true;
      });
      return;
    }

    if (!mounted) return;
    final appsProv = context.read<AppBlockProvider>();

    int totalMs = 0;
    final List<MapEntry<AppInfoModel, int>> resolved = [];

    usageMap.forEach((pkg, ms) {
      if (ms <= 0) return;
      // Filter out some system noise maybe?
      if (pkg == 'android' || pkg == 'com.android.systemui') return;

      final app = appsProv.apps.firstWhere(
        (a) => a.packageName == pkg,
        orElse: () => AppInfoModel(name: pkg, packageName: pkg, isBlocked: false),
      );
      totalMs += ms;
      resolved.add(MapEntry(app, ms));
    });

    resolved.sort((a, b) => b.value.compareTo(a.value)); // descending
    // Only keep top 15 to avoid clutter
    if (resolved.length > 15) {
      resolved.removeRange(15, resolved.length);
    }

    setState(() {
      _totalUsageMs = totalMs;
      _resolvedStats = resolved;
      _isLoading = false;
      _needsPermission = false;
    });
  }

  String _formatDuration(int ms) {
    if (ms == 0) return '0 m';
    final duration = Duration(milliseconds: ms);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '$hours h $minutes m';
    }
    return '$minutes m';
  }

  Color _getChartColor(int index) {
    final colors = [
      const Color(0xFF6C63FF),
      const Color(0xFF48C6EF),
      const Color(0xFFE44D26),
      const Color(0xFFFF8C42),
      const Color(0xFF43E97B),
      const Color(0xFF38F9D7),
      const Color(0xFFFA709A),
      const Color(0xFFFEE140),
      const Color(0xFF9B51E0),
      const Color(0xFFF2994A),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Overall Device Usage'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsage,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _needsPermission && _resolvedStats.isEmpty
              ? _buildPermissionPrompt(theme)
              : _buildReport(theme),
    );
  }

  Widget _buildPermissionPrompt(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.data_usage, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Usage Access Required',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'To view weekly app usage, please grant Usage Access permission to Freeze Scheduler in your Android Settings.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                await AppBlockService.openUsageSettings();
              },
              child: const Text('Open Settings'),
            ),
            TextButton(
              onPressed: _loadUsage,
              child: const Text('I have granted it'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReport(ThemeData theme) {
    if (_resolvedStats.isEmpty) {
      return Center(
        child: Text(
          'No usage data found.',
          style: theme.textTheme.titleMedium,
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: Column(
                  children: [
                    Text(
                      'Total Expected Device Time',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDuration(_totalUsageMs),
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: const Color(0xFF6C63FF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      height: 300,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 4,
                          centerSpaceRadius: 40,
                          sections: List.generate(_resolvedStats.length, (i) {
                            final entry = _resolvedStats[i];
                            final curMs = entry.value;
                            final percentage = curMs / _totalUsageMs * 100;
                            // Ensure percentage is rendered cleanly or skip small ones from labels
                            final label = percentage > 3 ? '${percentage.toStringAsFixed(1)}%' : '';
                            return PieChartSectionData(
                              color: _getChartColor(i),
                              value: curMs.toDouble(),
                              title: label,
                              radius: 80,
                              titleStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'App Breakdown (Top 15)',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) {
              final app = _resolvedStats[i].key;
              final curMs = _resolvedStats[i].value;
              final percentage = (curMs / _totalUsageMs) * 100;
              return ListTile(
                leading: app.icon != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          app.icon!,
                          width: 40,
                          height: 40,
                        ),
                      )
                    : Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _getChartColor(i),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            app.name[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                title: Text(app.name),
                subtitle: Text(_formatDuration(curMs)),
                trailing: Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _getChartColor(i),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
            childCount: _resolvedStats.length,
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}
