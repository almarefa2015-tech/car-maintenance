import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'voice_alert_service.dart';

class RatingService {
  static final InAppReview _inAppReview = InAppReview.instance;
  static const String _keyHasRated = 'user_has_rated_app';
  static const String _keyLastPromptDate = 'last_rating_prompt_date';
  static const String _keyPositiveActions = 'positive_actions_count';

  static Future<void> recordPositiveInteraction(BuildContext context, {bool triggerImmediately = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final hasRated = prefs.getBool(_keyHasRated) ?? false;
    if (hasRated) return;

    int actionsCount = (prefs.getInt(_keyPositiveActions) ?? 0) + 1;
    await prefs.setInt(_keyPositiveActions, actionsCount);

    final lastPromptStr = prefs.getString(_keyLastPromptDate);
    if (lastPromptStr != null) {
      final daysPassed = DateTime.now().difference(DateTime.parse(lastPromptStr)).inDays;
      if (daysPassed < 60) return;
    }

    if (triggerImmediately || actionsCount >= 2) {
      await prefs.setString(_keyLastPromptDate, DateTime.now().toIso8601String());
      if (context.mounted) {
        await _showRatingDialog(context);
      }
    }
  }

  static Future<void> _showRatingDialog(BuildContext context) async {
    final lang = await VoiceAlertService.getUserLanguageCode();
    final isAr = (lang == 'ar');

    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF16161C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
          ),
          title: Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFD4AF37), size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'هل ساعدك التطبيق اليوم؟' : 'Did the app help you today?',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: Text(
            isAr
                ? 'دعمك بتقييم 5 نجوم على متجر Google Play يساعدنا على الاستمرار وتطوير ميزات مجانية أكثر لسيارتك.'
                : 'Your 5-star rating on Google Play helps us keep improving and adding free features for your car.',
            style: const TextStyle(color: Colors.white70, height: 1.5, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                isAr ? 'لاحقاً' : 'Later',
                style: const TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE50914),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool(_keyHasRated, true);
                if (ctx.mounted) Navigator.pop(ctx);

                if (await _inAppReview.isAvailable()) {
                  await _inAppReview.requestReview();
                } else {
                  await _inAppReview.openStoreListing();
                }
              },
              icon: const Icon(Icons.thumb_up, color: Colors.white, size: 18),
              label: Text(
                isAr ? 'تقييم 5 نجوم ⭐' : 'Rate 5 Stars ⭐',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
