import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  String _password = '4321';
  String? _alertSoundPath;
  String _parentId = '1234';
  String _parentPassword = 'george';
  String _studentId = '5678';
  String _studentPassword = 'athul';
  String _parentSecurityQuestion = 'What is your favorite pet\'s name?';
  String _parentSecurityAnswer = '';
  String _studentSecurityQuestion = 'What is your favorite pet\'s name?';
  String _studentSecurityAnswer = '';
  String _uninstallPin = '';
  final Map<String, int> _appUsageStats = {};

  String get password => _password;
  String? get alertSoundPath => _alertSoundPath;
  String get parentId => _parentId;
  String get parentPassword => _parentPassword;
  String get studentId => _studentId;
  String get studentPassword => _studentPassword;
  String get parentSecurityQuestion => _parentSecurityQuestion;
  String get parentSecurityAnswer => _parentSecurityAnswer;
  String get studentSecurityQuestion => _studentSecurityQuestion;
  String get studentSecurityAnswer => _studentSecurityAnswer;
  String get uninstallPin => _uninstallPin;
  Map<String, int> get appUsageStats => _appUsageStats;

  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      try {
        await prefs.reload(); // Catch potential native reload errors
      } catch (e) {
        debugPrint('SharedPreferences reload error: $e');
      }

      _password = prefs.getString('schedule_password') ?? '4321';
      _alertSoundPath = prefs.getString('alert_sound_path');

      _parentId = prefs.getString('parent_id') ?? '1234';
      _parentPassword = prefs.getString('parent_pwd') ?? 'george';
      _studentId = prefs.getString('student_id') ?? '5678';
      _studentPassword = prefs.getString('student_pwd') ?? 'athul';
      _parentSecurityQuestion = prefs.getString('parent_sec_q') ?? 'What is your favorite pet\'s name?';
      _parentSecurityAnswer = prefs.getString('parent_sec_a') ?? '';
      _studentSecurityQuestion = prefs.getString('student_sec_q') ?? 'What is your favorite pet\'s name?';
      _studentSecurityAnswer = prefs.getString('student_sec_a') ?? '';
      _uninstallPin = prefs.getString('uninstall_pin') ?? '';

      // Weekly Reset Logic for Blocked Attempts
      final String? lastResetStr = prefs.getString('last_stats_reset');
      final now = DateTime.now();
      final daysSinceMonday = now.weekday - 1;
      final startOfThisWeek = DateTime(now.year, now.month, now.day).subtract(Duration(days: daysSinceMonday));
      
      if (lastResetStr != null) {
        final lastResetDate = DateTime.tryParse(lastResetStr);
        if (lastResetDate != null && lastResetDate.isBefore(startOfThisWeek)) {
          final statsKeysToClear = prefs.getKeys().where((k) => k.startsWith('stat_')).toList();
          for (final k in statsKeysToClear) {
            await prefs.remove(k);
          }
          await prefs.setString('last_stats_reset', startOfThisWeek.toIso8601String());
        }
      } else {
        await prefs.setString('last_stats_reset', startOfThisWeek.toIso8601String());
      }

      // Safely load simple stats
      final statsKeys = prefs.getKeys().where((k) => k.startsWith('stat_'));
      _appUsageStats.clear();
      for (final key in statsKeys) {
        final pkg = key.replaceFirst('stat_', '');
        try {
          final val = prefs.get(key);
          if (val is num) {
            _appUsageStats[pkg] = val.toInt();
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Settings error: $e');
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  Future<void> setAlertSoundPath(String path) async {
    _alertSoundPath = path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alert_sound_path', path);
    notifyListeners();
  }

  Future<void> updateParentCredentials(String id, String pwd) async {
    _parentId = id;
    _parentPassword = pwd;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('parent_id', id);
    await prefs.setString('parent_pwd', pwd);
    notifyListeners();
  }

  Future<void> updateStudentCredentials(String id, String pwd) async {
    _studentId = id;
    _studentPassword = pwd;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('student_id', id);
    await prefs.setString('student_pwd', pwd);
    notifyListeners();
  }

  Future<bool> changePassword(String currentPwd, String newPwd) async {
    if (_password == currentPwd) {
      _password = newPwd;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('schedule_password', _password);
      notifyListeners();
      return true;
    }
    return false;
  }

  bool verifyPassword(String input) {
    return _password == input;
  }

  Future<void> incrementUsage(String packageName) async {
    final current = _appUsageStats[packageName] ?? 0;
    _appUsageStats[packageName] = current + 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('stat_$packageName', current + 1);
    notifyListeners();
  }

  Future<void> updateParentSecurityQuestion(String question, String answer) async {
    _parentSecurityQuestion = question;
    _parentSecurityAnswer = answer.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('parent_sec_q', _parentSecurityQuestion);
    await prefs.setString('parent_sec_a', _parentSecurityAnswer);
    notifyListeners();
  }

  Future<void> updateStudentSecurityQuestion(String question, String answer) async {
    _studentSecurityQuestion = question;
    _studentSecurityAnswer = answer.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('student_sec_q', _studentSecurityQuestion);
    await prefs.setString('student_sec_a', _studentSecurityAnswer);
    notifyListeners();
  }

  bool verifyParentSecurityAnswer(String answer) {
    if (_parentSecurityAnswer.isEmpty) return false;
    return _parentSecurityAnswer == answer.trim().toLowerCase();
  }

  bool verifyStudentSecurityAnswer(String answer) {
    if (_studentSecurityAnswer.isEmpty) return false;
    return _studentSecurityAnswer == answer.trim().toLowerCase();
  }

  Future<void> updateUninstallPin(String pin) async {
    _uninstallPin = pin;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('uninstall_pin', _uninstallPin);
    
    // Attempt to sync to native, but safely handle if AppBlockService doesn't have it yet
    notifyListeners();
  }

  bool verifyUninstallPin(String pin) {
    if (_uninstallPin.isEmpty) return true; // not set yet
    return _uninstallPin == pin;
  }

  Future<bool> resetParentPassword(String answer, String newPwd) async {
    if (verifyParentSecurityAnswer(answer)) {
      _parentPassword = newPwd;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('parent_pwd', newPwd);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> resetStudentPassword(String answer, String newPwd) async {
    if (verifyStudentSecurityAnswer(answer)) {
      _studentPassword = newPwd;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('student_pwd', newPwd);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> resetSchedulePassword(String answer, String newPwd, bool isParent) async {
    final verified = isParent ? verifyParentSecurityAnswer(answer) : verifyStudentSecurityAnswer(answer);
    if (verified) {
      _password = newPwd;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('schedule_password', newPwd);
      notifyListeners();
      return true;
    }
    return false;
  }
}
