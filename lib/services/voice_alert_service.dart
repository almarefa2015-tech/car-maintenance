import 'dart:ui';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VoiceAlertService {
  static final FlutterTts _tts = FlutterTts();
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<String> getUserLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString('app_language');
    if (savedLang != null) return savedLang;

    final deviceLang = PlatformDispatcher.instance.locale.languageCode;
    return (deviceLang == 'ar') ? 'ar' : 'en';
  }

  static Future<void> init() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await _notifications.initialize(
      const InitializationSettings(android: androidSettings),
    );

    final lang = await getUserLanguageCode();
    await _configureTtsLanguage(lang);
  }

  static Future<void> _configureTtsLanguage(String langCode) async {
    if (langCode == 'ar') {
      await _tts.setLanguage("ar-SA");
    } else {
      await _tts.setLanguage("en-US");
    }
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  static Future<void> triggerVoiceAlert({
    required int id,
    required String titleAr,
    required String titleEn,
    required String bodyAr,
    required String bodyEn,
    required String spokenAr,
    required String spokenEn,
    bool isUrgent = false,
  }) async {
    final lang = await getUserLanguageCode();
    final isAr = lang == 'ar';

    await _configureTtsLanguage(lang);

    final title = isAr ? titleAr : titleEn;
    final body = isAr ? bodyAr : bodyEn;
    final spokenText = isAr ? spokenAr : spokenEn;

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'car_voice_alerts',
      'Car Maintenance & Safety Alerts',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
    );

    await _notifications.show(
      id,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );

    await Future.delayed(const Duration(milliseconds: 1200));

    if (isUrgent) {
      final urgentPrefix = isAr
          ? "تحذير هام! $spokenText. أكرر: $spokenText"
          : "Attention! $spokenText. Repeat: $spokenText";
      await _tts.speak(urgentPrefix);
    } else {
      await _tts.speak(spokenText);
    }
  }
}
