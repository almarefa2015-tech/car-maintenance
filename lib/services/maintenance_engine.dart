import 'package:shared_preferences/shared_preferences.dart';
import '../models/maintenance_item.dart';
import 'storage_service.dart';
import 'voice_alert_service.dart';

class MaintenanceEngine {
  static Future<void> evaluateAllItems({int? liveOdometerKm}) async {
    final items = await StorageService.getMaintenanceItems();
    final currentKm = liveOdometerKm ?? await StorageService.getOdometer();
    final prefs = await SharedPreferences.getInstance();

    for (var item in items) {
      final drivenKm = (currentKm - item.lastServiceKm).clamp(0, 999999);
      final remainingKm = item.nextDueKm - currentKm;
      final remainingDays = item.nextDueDate.difference(DateTime.now()).inDays;

      final lastNotifiedKey = 'notified_${item.id}';
      final lastNotifiedStr = prefs.getString(lastNotifiedKey);
      if (lastNotifiedStr != null) {
        final daysSinceAlert =
            DateTime.now().difference(DateTime.parse(lastNotifiedStr)).inDays;
        if (daysSinceAlert < 7) continue;
      }

      // الحالة 1: انتهى الوقت (90 يوماً مثلاً) والسيارة لم تقطع الكيلومترات المطلوبة
      if (remainingDays <= 0 && remainingKm > 0) {
        await prefs.setString(lastNotifiedKey, DateTime.now().toIso8601String());

        await VoiceAlertService.triggerVoiceAlert(
          id: item.id,
          titleAr: 'تنبيه صيانة زمني: ${item.name} ⏳',
          titleEn: 'Time-Based Maintenance: ${item.spokenNameEn} ⏳',
          bodyAr:
              'مشيت $drivenKm كم فقط من أصل ${item.intervalKm} كم، بس يفضل تغير ${item.name} لمرور ${item.intervalDays} يوم.',
          bodyEn:
              'You drove only $drivenKm km of ${item.intervalKm} km, but ${item.intervalDays} days have passed. Replacement is recommended.',
          spokenAr:
              'تنبيه صيانة. لقد قطعت $drivenKm كيلومتر فقط، ولكن يفضل تغيير ${item.name} الآن لمرور ${item.intervalDays} يوماً.',
          spokenEn:
              'Maintenance alert. You only drove $drivenKm kilometers, but it is recommended to change your ${item.spokenNameEn} because ${item.intervalDays} days have passed.',
          isUrgent: false,
        );
      }
      // الحالة 2: السيارة قطعت المسافة المطلوبة (أو تجاوزتها) قبل انتهاء الوقت
      else if (remainingKm <= 0) {
        await prefs.setString(lastNotifiedKey, DateTime.now().toIso8601String());

        await VoiceAlertService.triggerVoiceAlert(
          id: item.id,
          titleAr: 'حان موعد الصيانة: ${item.name} 🚗',
          titleEn: 'Maintenance Due: ${item.spokenNameEn} 🚗',
          bodyAr: 'وصلت إلى $currentKm كم (قطعت $drivenKm كم منذ آخر صيانة). حان وقت التغيير.',
          bodyEn: 'Odometer reached $currentKm km ($drivenKm km driven). Time for service.',
          spokenAr:
              'حان موعد صيانة السيارة. لقد قطعت المسافة المحددة لـ ${item.name}. يرجى التغيير قريباً.',
          spokenEn:
              'Car maintenance due. You have reached the distance limit for ${item.spokenNameEn}. Please service soon.',
          isUrgent: false,
        );
      }
    }
  }
}
