import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/maintenance_item.dart';

class StorageService {
  static const String _keyItems = 'maintenance_items_list_v2';
  static const String _keyOdometer = 'current_odometer_km';
  static const String _keyCountry = 'user_country_code';
  static const String _keyIsPrecisionMode = 'is_precision_mode';
  static const String _keyInstallDate = 'app_install_timestamp';
  static const String _keyBasicUnlocked = 'is_basic_unlocked';
  static const String _keyProObdUnlocked = 'is_pro_obd_unlocked';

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

  // إدارة الفترة التجريبية (14 يوماً) والباقات الثلاث
  static Future<void> initTrialIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyInstallDate)) {
      await prefs.setInt(_keyInstallDate, DateTime.now().millisecondsSinceEpoch);
    }
  }

  static Future<int> remainingTrialDays() async {
    final prefs = await SharedPreferences.getInstance();
    final startMs = prefs.getInt(_keyInstallDate) ?? DateTime.now().millisecondsSinceEpoch;
    final startDate = DateTime.fromMillisecondsSinceEpoch(startMs);
    final elapsedDays = DateTime.now().difference(startDate).inDays;
    final remaining = 14 - elapsedDays;
    return remaining > 0 ? remaining : 0;
  }

  static Future<bool> isBasicUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getBool(_keyBasicUnlocked) ?? false) ||
        (prefs.getBool(_keyProObdUnlocked) ?? false);
  }

  static Future<bool> isProObdUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyProObdUnlocked) ?? false;
  }

  static Future<void> setBasicUnlocked(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyBasicUnlocked, value);
  }

  static Future<void> setProObdUnlocked(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyProObdUnlocked, value);
    if (value) await prefs.setBool(_keyBasicUnlocked, true);
  }

  // إخفاء الإعلانات عند شراء أي باقة
  static Future<bool> isAdFree() async {
    return await isBasicUnlocked() || await isProObdUnlocked();
  }

  // صلاحية الوصول لميزات OBD-II والفحص الشامل
  static Future<bool> canUseObdFeatures() async {
    // All features are free while paid plans are switched off (ads-only version).
    return true;
    // ignore: dead_code
    if (await isProObdUnlocked()) return true;
    return (await remainingTrialDays()) > 0;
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
        MaintenanceItem(
          id: 105,
          name: 'تغيير زيت القير (ناقل الحركة)',
          spokenNameEn: 'transmission fluid',
          lastServiceKm: currentKm,
          intervalKm: 60000,
          lastServiceDate: DateTime.now(),
          intervalDays: 730,
        ),
        MaintenanceItem(
          id: 106,
          name: 'تغيير البواجي (شمعات الاحتراق)',
          spokenNameEn: 'spark plugs',
          lastServiceKm: currentKm,
          intervalKm: 40000,
          lastServiceDate: DateTime.now(),
          intervalDays: 365,
        ),
        MaintenanceItem(
          id: 107,
          name: 'تغيير فلتر المكيف',
          spokenNameEn: 'cabin air filter',
          lastServiceKm: currentKm,
          intervalKm: 20000,
          lastServiceDate: DateTime.now(),
          intervalDays: 180,
        ),
        MaintenanceItem(
          id: 108,
          name: 'فحص وتغيير البطارية',
          spokenNameEn: 'car battery',
          lastServiceKm: currentKm,
          intervalKm: 50000,
          lastServiceDate: DateTime.now(),
          intervalDays: 540,
        ),
        MaintenanceItem(
          id: 109,
          name: 'فحص سير المكينة والسيور',
          spokenNameEn: 'serpentine and timing belt',
          lastServiceKm: currentKm,
          intervalKm: 80000,
          lastServiceDate: DateTime.now(),
          intervalDays: 730,
        ),
        MaintenanceItem(
          id: 110,
          name: 'فحص ماء الرديتر ونظام التبريد',
          spokenNameEn: 'radiator coolant',
          lastServiceKm: currentKm,
          intervalKm: 40000,
          lastServiceDate: DateTime.now(),
          intervalDays: 365,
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
