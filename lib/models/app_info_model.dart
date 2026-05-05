import 'dart:typed_data';

class AppInfoModel {
  final String name;
  final String packageName;
  final Uint8List? icon;
  bool isBlocked;

  AppInfoModel({
    required this.name,
    required this.packageName,
    this.icon,
    this.isBlocked = false,
  });
}
