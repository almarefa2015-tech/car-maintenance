import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'storage_service.dart';

class MonetizationService {
  // معرفات Google الاختبارية الرسمية — استبدلها بمعرفات AdMob الحقيقية قبل النشر
  static const String bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';

  // معرفات المنتجات الثلاثة في Google Play Console
  static const String basicAnnualId = 'basic_annual_sub';       // $4.99 سنوياً
  static const String basicLifetimeId = 'basic_lifetime_unlock'; // $9.99 مدى الحياة
  static const String proObdAnnualId = 'pro_obd_annual_sub';     // $14.99 سنوياً (باقة الفحص الشامل OBD-II)

  static InterstitialAd? _interstitialAd;
  static int _actionCounter = 0;
  static StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  static Future<void> initialize() async {
    await StorageService.initTrialIfNeeded();
    await MobileAds.instance.initialize();
    _listenToPurchases();
    loadInterstitialAd();
  }

  static void _listenToPurchases() {
    final purchaseStream = InAppPurchase.instance.purchaseStream;
    _purchaseSub?.cancel();
    _purchaseSub = purchaseStream.listen((purchases) async {
      for (final purchase in purchases) {
        if (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) {
          if (purchase.productID == proObdAnnualId) {
            await StorageService.setProObdUnlocked(true);
          } else if (purchase.productID == basicAnnualId ||
              purchase.productID == basicLifetimeId) {
            await StorageService.setBasicUnlocked(true);
          }
          if (purchase.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(purchase);
          }
        }
      }
    });
  }

  static Future<bool> purchasePlan(String productId) async {
    final available = await InAppPurchase.instance.isAvailable();
    if (!available) return false;

    final response = await InAppPurchase.instance.queryProductDetails({productId});
    if (response.productDetails.isEmpty) return false;

    final product = response.productDetails.first;
    final param = PurchaseParam(productDetails: product);
    return InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  static Future<void> restorePurchases() async {
    await InAppPurchase.instance.restorePurchases();
  }

  static void loadInterstitialAd() async {
    if (await StorageService.isAdFree()) return;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  static Future<void> showInterstitialIfEligible() async {
    if (await StorageService.isAdFree()) return;
    _actionCounter++;
    if (_actionCounter % 3 != 0) return;

    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          loadInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          loadInterstitialAd();
        },
      );
      _interstitialAd!.show();
      _interstitialAd = null;
    } else {
      loadInterstitialAd();
    }
  }

  // نافذة اختيار الباقات الثلاث بتصميم أسود وذهبي فاخر
  static Future<void> showPlansSheet(BuildContext context, {bool obdRequired = false}) async {
    final trialDays = await StorageService.remainingTrialDays();
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF14151A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              obdRequired ? 'تفعيل باقة الفحص الشامل (OBD-II)' : 'باقات الترقية وإزالة الإعلانات',
              style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 19, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              trialDays > 0
                  ? 'متبقي لديك $trialDays يوماً في الفترة التجريبية المجانية'
                  : 'انتهت الفترة التجريبية (14 يوماً) — اختر الباقة المناسبة لك',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            _buildPlanCard(
              ctx,
              title: 'الباقة الأساسية — سنوي',
              subtitle: 'تتبع الصيانة والتنبيهات الذكية + بدون إعلانات',
              price: '\$4.99 / سنة',
              productId: basicAnnualId,
              isHighlighted: false,
            ),
            const SizedBox(height: 10),
            _buildPlanCard(
              ctx,
              title: 'الباقة الأساسية — مدى الحياة',
              subtitle: 'ادفع مرة واحدة للأبد + بدون إعلانات',
              price: '\$9.99 مدى الحياة',
              productId: basicLifetimeId,
              isHighlighted: false,
            ),
            const SizedBox(height: 10),
            _buildPlanCard(
              ctx,
              title: 'باقة الفحص الشامل OBD-II — سنوي',
              subtitle: 'فحص الأعطال بالبلوتوث + الصوت والكاميرا + الصيانة + بدون إعلانات',
              price: '\$14.99 / سنة',
              productId: proObdAnnualId,
              isHighlighted: true,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () async {
                await restorePurchases();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('استعادة المشتريات السابقة', style: TextStyle(color: Colors.white60, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildPlanCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String price,
    required String productId,
    required bool isHighlighted,
  }) {
    return InkWell(
      onTap: () async {
        await purchasePlan(productId);
        if (context.mounted) Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isHighlighted ? const Color(0xFF231F14) : const Color(0xFF1C1D24),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isHighlighted ? const Color(0xFFD4AF37) : Colors.white24,
            width: isHighlighted ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFD4AF37),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                price,
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProBannerAdWidget extends StatefulWidget {
  const ProBannerAdWidget({super.key});

  @override
  State<ProBannerAdWidget> createState() => _ProBannerAdWidgetState();
}

class _ProBannerAdWidgetState extends State<ProBannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _initBanner();
  }

  Future<void> _initBanner() async {
    if (await StorageService.isAdFree()) return;
    final banner = BannerAd(
      adUnitId: MonetizationService.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    await banner.load();
    if (mounted) _bannerAd = banner;
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      color: const Color(0xFF0B0B0E),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

class Gold3DAppLogo extends StatelessWidget {
  final String title;
  const Gold3DAppLogo({super.key, this.title = 'صيانة السيارة'});

  @override
  Widget build(BuildContext context) {
    const double size = 23.0;
    const FontWeight weight = FontWeight.w900;

    TextStyle baseStyle({Paint? foreground, Color? color, List<Shadow>? shadows}) {
      return TextStyle(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0.4,
        foreground: foreground,
        color: color,
        shadows: shadows,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1. طبقة العمق السفلي ثلاثي الأبعاد (3D Extrusion)
        Transform.translate(
          offset: const Offset(0, 3.2),
          child: Text(
            title,
            style: baseStyle(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 6.8
                ..strokeJoin = StrokeJoin.round
                ..color = const Color(0xFF4A3006),
              shadows: const [
                Shadow(color: Color(0xCC000000), offset: Offset(0, 4), blurRadius: 8),
              ],
            ),
          ),
        ),
        // 2. طبقة الحافة الذهبية السميكة اللامعة (Gold Bevel Rim)
        Text(
          title,
          style: baseStyle(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6.0
              ..strokeJoin = StrokeJoin.round
              ..shader = const LinearGradient(
                colors: [
                  Color(0xFFFFF6C3),
                  Color(0xFFE5B842),
                  Color(0xFF9A6814),
                  Color(0xFFFFDF73),
                ],
                stops: [0.0, 0.45, 0.75, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ).createShader(const Rect.fromLTWH(0, 0, 240, 45)),
          ),
        ),
        // 3. طبقة التعبئة المعدنية الداكنة بالداخل (Glossy Dark Core)
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Color(0xFF2B3548),
              Color(0xFF0F141F),
              Color(0xFF1A2233),
            ],
            stops: [0.0, 0.55, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(bounds),
          child: Text(
            title,
            style: baseStyle(color: Colors.white),
          ),
        ),
        // 4. لمعة زجاجية خفيفة في النصف العلوي من الحروف
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              Colors.white.withOpacity(0.32),
              Colors.white.withOpacity(0.0),
            ],
            stops: const [0.0, 0.48],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(bounds),
          child: Text(
            title,
            style: baseStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
