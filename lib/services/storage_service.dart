import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/maintenance_item.dart';

class StorageService {
  static const String _keyItems = 'maintenance_items_list';
  static const String _keyOdometer = 'current_odometer_km';
  static const String _keyCountry = 'user_country_code';
  static const String _keyIsPrecisionMode = 'is_precision_mode';

  static Future<int> getOdometer() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyOdometer) ?? 100000;
  }

  static Future<void> setOdometer(int km) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyOdometer, km);
  }

  static Future<String> getCountryCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyCountry) ?? 'SA';
  }

  static Future<void> setCountryCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCountry, code);
  }

  static Future<bool> isPrecisionMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsPrecisionMode) ?? false;
  }

  static Future<void> setPrecisionMode(bool isPrecision) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsPrecisionMode, isPrecision);
  }

  static Future<List<MaintenanceItem>> getMaintenanceItems() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyItems);

    if (jsonString == null) {
      final currentKm = await getOdometer();
      final defaultItems = [
        MaintenanceItem(
          id: 101,
          name: 'تغيير زيت المحرك والفلتر',
          spokenNameEn: 'engine oil and filter',
          lastServiceKm: currentKm,
          intervalKm: 5000,
          lastServiceDate: DateTime.now(),
          intervalDays: 90,
        ),
        MaintenanceItem(
          id: 102,
          name: 'فحص فحمات (تيل) الفرامل',
          spokenNameEn: 'brake pads',
          lastServiceKm: currentKm,
          intervalKm: 20000,
          lastServiceDate: DateTime.now(),
          intervalDays: 180,
        ),
        MaintenanceItem(
          id: 103,
          name: 'تغيير فلتر هواء المحرك',
          spokenNameEn: 'engine air filter',
          lastServiceKm: currentKm,
          intervalKm: 15000,
          lastServiceDate: DateTime.now(),
          intervalDays: 180,
        ),
        MaintenanceItem(
          id: 104,
          name: 'تدوير وضبط ضغط الإطارات',
          spokenNameEn: 'tires rotation and pressure',
          lastServiceKm: currentKm,
          intervalKm: 10000,
          lastServiceDate: DateTime.now(),
          intervalDays: 120,
        ),
      ];
      await saveMaintenanceItems(defaultItems);
      return defaultItems;
    }

    final List decoded = jsonDecode(jsonString);
    return decoded.map((e) => MaintenanceItem.fromJson(e)).toList();
  }

  static Future<void> saveMaintenanceItems(List<MaintenanceItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_keyItems, encoded);
  }
}
