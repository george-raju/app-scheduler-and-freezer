import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/settings_provider.dart';
import '../providers/app_block_provider.dart';
import '../models/app_info_model.dart';
import '../widgets/app_drawer.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.watch<SettingsProvider>().appUsageStats;
    final appsProv = context.watch<AppBlockProvider>();

    int totalAttempts = 0;
    stats.forEach((_, count) => totalAttempts += count);

    // Filter to positive stats and resolve AppInfoModel
    final List<MapEntry<AppInfoModel, int>> resolvedStats = [];

    stats.forEach((pkg, count) {
      if (count <= 0) return;
      final app = appsProv.apps.firstWhere(
        (a) => a.packageName == pkg,
        orElse: () => AppInfoModel(name: pkg, packageName: pkg, isBlocked: true),
      );
      resolvedStats.add(MapEntry(app, count));
    });

    resolvedStats.sort((a, b) => b.value.compareTo(a.value)); // descending by count

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Usage Report'),
        elevation: 0,
      ),
      drawer: const AppDrawer(),
      body: resolvedStats.isEmpty
          ? Center(
              child: Text(
                'No usage blocked during focus mode yet.',
                style: theme.textTheme.titleMedium,
              ),
            )
          : CustomScrollView(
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
                              'Total Blocked Attempts',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$totalAttempts',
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
                                  sections: List.generate(resolvedStats.length, (i) {
                                    final entry = resolvedStats[i];
                                    final percentage = (entry.value / totalAttempts) * 100;
                                    final color = _getChartColor(i);
                                    return PieChartSectionData(
                                      color: color,
                                      value: entry.value.toDouble(),
                                      title: '${percentage.toStringAsFixed(1)}%',
                                      radius: 80,
                                      titleStyle: const TextStyle(
                                        fontSize: 14,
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
                      'App Breakdown',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final app = resolvedStats[i].key;
                      final count = resolvedStats[i].value;
                      final percentage = (count / totalAttempts) * 100;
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
                        subtitle: Text('$count attempts during focus mode'),
                        trailing: Text(
                          '${percentage.toStringAsFixed(1)}%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: _getChartColor(i),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                    childCount: resolvedStats.length,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
    );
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
    ];
    return colors[index % colors.length];
  }
}
