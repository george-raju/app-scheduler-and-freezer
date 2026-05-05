import 'package:flutter/foundation.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_info_model.dart';
import '../services/app_block_service.dart';

class AppBlockProvider extends ChangeNotifier {
  List<AppInfoModel> _apps = [];
  Set<String> _blockedPackages = {};
  bool _isLoading = false;
  String _searchQuery = '';

  List<AppInfoModel> get apps {
    if (_searchQuery.isEmpty) return _apps;
    return _apps
        .where((a) => a.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Set<String> get blockedPackages => _blockedPackages;
  bool get isLoading => _isLoading;
  int get blockedCount => _blockedPackages.length;
  String get searchQuery => _searchQuery;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> loadInstalledApps() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Load persisted blocked list first
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('blocked_packages') ?? [];
      _blockedPackages = saved.toSet();

      // Get installed apps
      List<AppInfo> installed = await InstalledApps.getInstalledApps(
        true,
        true,
      );

      // Filter out system-critical apps
      const systemPackages = {
        'com.android.settings',
        'com.android.systemui',
        'com.example.freeze_scheduler',
      };

      _apps = installed
          .where((a) => !systemPackages.contains(a.packageName))
          .map(
            (a) => AppInfoModel(
              name: a.name,
              packageName: a.packageName,
              icon: a.icon,
              isBlocked: _blockedPackages.contains(a.packageName),
            ),
          )
          .toList();

      _apps.sort((a, b) {
        // Blocked apps first, then alphabetical
        if (a.isBlocked != b.isBlocked) return a.isBlocked ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    } catch (e) {
      print('Error loading apps: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleBlock(String packageName) async {
    if (_blockedPackages.contains(packageName)) {
      _blockedPackages.remove(packageName);
    } else {
      _blockedPackages.add(packageName);
    }

    // Update model
    for (final app in _apps) {
      if (app.packageName == packageName) {
        app.isBlocked = _blockedPackages.contains(packageName);
      }
    }

    // Persist
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('blocked_packages', _blockedPackages.toList());

    // Sync to native
    await AppBlockService.updateBlockedApps(_blockedPackages.toList());

    notifyListeners();
  }

  Future<void> setBlockedPackages(Set<String> packages) async {
    _blockedPackages = packages;
    for (final app in _apps) {
      app.isBlocked = _blockedPackages.contains(app.packageName);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('blocked_packages', _blockedPackages.toList());
    await AppBlockService.updateBlockedApps(_blockedPackages.toList());

    notifyListeners();
  }

  Future<void> syncToNative() async {
    await AppBlockService.updateBlockedApps(_blockedPackages.toList());
  }

  Future<void> clearAllBlocks() async {
    _blockedPackages.clear();
    for (final app in _apps) {
      app.isBlocked = false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('blocked_packages', []);
    await AppBlockService.updateBlockedApps([]);

    notifyListeners();
  }
}
