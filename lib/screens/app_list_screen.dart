import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_block_provider.dart';
import '../providers/schedule_provider.dart';
import '../widgets/app_tile.dart';
import '../widgets/app_drawer.dart';

class AppListScreen extends StatefulWidget {
  const AppListScreen({super.key});

  @override
  State<AppListScreen> createState() => _AppListScreenState();
}

class _AppListScreenState extends State<AppListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppBlockProvider>().loadInstalledApps();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<AppBlockProvider>();

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text(
          'Installed Apps',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              label: Text(
                '${provider.blockedCount} blocked',
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: theme.colorScheme.error.withOpacity(0.15),
              labelStyle: TextStyle(color: theme.colorScheme.error),
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (q) => provider.setSearchQuery(q),
              decoration: InputDecoration(
                hintText: 'Search apps...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // App list
          Expanded(
            child: provider.isLoading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFF6C63FF)),
                        SizedBox(height: 16),
                        Text('Loading installed apps...'),
                      ],
                    ),
                  )
                : provider.apps.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.apps,
                          size: 64,
                          color: theme.colorScheme.onSurfaceVariant.withOpacity(
                            0.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          provider.searchQuery.isNotEmpty
                              ? 'No apps match your search'
                              : 'No apps found',
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: provider.apps.length,
                    itemBuilder: (context, index) {
                      final app = provider.apps[index];
                      return AppTile(
                        app: app,
                        onToggle: (_) {
                          final scheduleProvider = context
                              .read<ScheduleProvider>();
                          if (app.isBlocked &&
                              scheduleProvider.activeSchedules.isNotEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Cannot unblock apps while a schedule is active.',
                                ),
                              ),
                            );
                            return;
                          }
                          provider.toggleBlock(app.packageName);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
