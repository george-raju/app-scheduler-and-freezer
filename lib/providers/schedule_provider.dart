import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/freeze_schedule.dart';
import '../services/notification_service.dart';
import '../services/app_block_service.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import '../main.dart';
import 'package:provider/provider.dart';
import 'app_block_provider.dart';

class ScheduleProvider extends ChangeNotifier {
  List<FreezeSchedule> _schedules = [];
  static const _storageKey = 'freeze_schedules';
  Timer? _pollingTimer;
  Set<String> _previouslyActiveIds = {};
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<FreezeSchedule> get schedules => _schedules;
  int get activeCount => _schedules.where((s) => s.isActiveNow()).length;
  int get enabledCount => _schedules.where((s) => s.isEnabled).length;

  List<FreezeSchedule> get activeSchedules =>
      _schedules.where((s) => s.isActiveNow()).toList();

  /// Get the union of all blocked packages from currently active schedules.
  Set<String> get currentlyBlockedPackages {
    final packages = <String>{};
    for (final schedule in activeSchedules) {
      packages.addAll(schedule.blockedPackages);
    }
    return packages;
  }

  Future<void> loadSchedules() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_storageKey);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      _schedules = FreezeSchedule.decodeList(jsonStr);
      await AppBlockService.updateSchedules(jsonStr);
    } else {
      await AppBlockService.updateSchedules('[]');
    }
    _previouslyActiveIds = activeSchedules.map((s) => s.id).toSet();
    
    // Auto-disable schedules that have ended
    // We cannot easily determine if a recurring schedule just ended while the app was killed,
    // but we can ensure the blocked list is cleared if NO schedule is active.
    if (activeSchedules.isEmpty) {
      final context = navigatorKey.currentContext;
      if (context != null) {
        // Wait a frame if possible, or just call it directly since provider isn't building yet
        Future.microtask(() => context.read<AppBlockProvider>().clearAllBlocks());
      }
    }

    _initPolling();
    notifyListeners();
  }

  void _initPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 1), (_) => _checkScheduleTransitions());
  }

  Future<void> _checkScheduleTransitions() async {
    final currentlyActive = activeSchedules.map((s) => s.id).toSet();
    bool changed = false;

    // Check newly active
    for (final id in currentlyActive) {
      if (!_previouslyActiveIds.contains(id)) {
         final sched = _schedules.firstWhere((s) => s.id == id);
         await NotificationService.showFreezeStarted(sched.name);
         await _playAlertSound();
         await AppBlockService.snoozeExistingNotifications();
         changed = true;
      }
    }
    
    // Check newly inactive
    for (final id in _previouslyActiveIds) {
      if (!currentlyActive.contains(id)) {
         final sched = _schedules.cast<FreezeSchedule?>().firstWhere((s) => s?.id == id, orElse: () => null);
         if (sched != null && sched.isEnabled) {
           await NotificationService.showFreezeEnded(sched.name);
           await _playAlertSound();
           
           // Auto-turn off the schedule
           sched.isEnabled = false;
           await _save();
           
           changed = true;
         }
      }
    }
    
    if (_previouslyActiveIds.isNotEmpty && currentlyActive.isEmpty) {
      final context = navigatorKey.currentContext;
      if (context != null) {
        context.read<AppBlockProvider>().clearAllBlocks();
      }
    }

    if (changed) {
      _previouslyActiveIds = currentlyActive;
      notifyListeners();
    } else {
      _previouslyActiveIds = currentlyActive;
    }
  }

  Future<void> _playAlertSound() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('alert_sound_path');
    if (path != null && path.isNotEmpty) {
      try {
        await _audioPlayer.play(DeviceFileSource(path));
      } catch (e) {
        debugPrint('Error playing alert sound: $e');
      }
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = FreezeSchedule.encodeList(_schedules);
    await prefs.setString(_storageKey, jsonStr);
    await AppBlockService.updateSchedules(jsonStr);
  }

  Future<void> addSchedule(FreezeSchedule schedule) async {
    _schedules.add(schedule);
    await _save();
    notifyListeners();
  }

  Future<void> updateSchedule(FreezeSchedule schedule) async {
    final index = _schedules.indexWhere((s) => s.id == schedule.id);
    if (index != -1) {
      _schedules[index] = schedule;
      await _save();
      notifyListeners();
    }
  }

  Future<void> deleteSchedule(String id) async {
    _schedules.removeWhere((s) => s.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> toggleSchedule(String id) async {
    final index = _schedules.indexWhere((s) => s.id == id);
    if (index != -1) {
      _schedules[index].isEnabled = !_schedules[index].isEnabled;
      await _save();
      notifyListeners();
    }
  }
}
