import 'dart:convert';

class FreezeSchedule {
  String id;
  String name;
  List<String> blockedPackages;
  int startHour;
  int startMinute;
  int endHour;
  int endMinute;
  List<int> daysOfWeek; // 1=Mon, 7=Sun
  bool isEnabled;

  FreezeSchedule({
    required this.id,
    required this.name,
    required this.blockedPackages,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.daysOfWeek,
    this.isEnabled = true,
  });

  bool isActiveNow() {
    final now = DateTime.now();
    final currentDay = now.weekday; // 1=Mon, 7=Sun
    if (!daysOfWeek.contains(currentDay)) return false;
    if (!isEnabled) return false;

    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = startHour * 60 + startMinute;
    final endMinutes = endHour * 60 + endMinute;

    if (startMinutes <= endMinutes) {
      return nowMinutes >= startMinutes && nowMinutes < endMinutes;
    } else {
      // Overnight schedule
      return nowMinutes >= startMinutes || nowMinutes < endMinutes;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'blockedPackages': blockedPackages,
    'startHour': startHour,
    'startMinute': startMinute,
    'endHour': endHour,
    'endMinute': endMinute,
    'daysOfWeek': daysOfWeek,
    'isEnabled': isEnabled,
  };

  factory FreezeSchedule.fromJson(Map<String, dynamic> json) => FreezeSchedule(
    id: json['id'] as String,
    name: json['name'] as String,
    blockedPackages: List<String>.from(json['blockedPackages'] as List),
    startHour: json['startHour'] as int,
    startMinute: json['startMinute'] as int,
    endHour: json['endHour'] as int,
    endMinute: json['endMinute'] as int,
    daysOfWeek: List<int>.from(json['daysOfWeek'] as List),
    isEnabled: json['isEnabled'] as bool? ?? true,
  );

  static String encodeList(List<FreezeSchedule> schedules) =>
      jsonEncode(schedules.map((s) => s.toJson()).toList());

  static List<FreezeSchedule> decodeList(String jsonStr) {
    final list = jsonDecode(jsonStr) as List;
    return list
        .map((e) => FreezeSchedule.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
