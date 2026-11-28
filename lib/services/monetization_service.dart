import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'storage_service.dart';

class MonetizationService {
  // معرفات Google الاختبارية الرسمية — استبدلها بمعرفات AdMob الحقيقية قبل النشر
  static const String bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';

  // معرف منتج الاشتراك السنوي في Google Play Console
  static const String annualSubscriptionId = 'annual_pro_subscription';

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
          await StorageService.setProSubscribed(true);
          if (purchase.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(purchase);
          }
        }
      }
    });
  }

  static Future<bool> buyAnnualSubscription() async {
    final available = await InAppPurchase.instance.isAvailable();
    if (!available) return false;

    final response = await InAppPurchase.instance.queryProductDetails({annualSubscriptionId});
    if (response.productDetails.isEmpty) return false;

    final product = response.productDetails.first;
    final param = PurchaseParam(productDetails: product);
    return InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  static Future<void> restorePurchases() async {
    await InAppPurchase.instance.restorePurchases();
  }

  static void loadInterstitialAd() async {
    if (await StorageService.isProSubscribed()) return;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  // يعرض الإعلان الشامل كل 3 عمليات للمستخدم غير المشترك
  static Future<void> showInterstitialIfEligible() async {
    if (await StorageService.isProSubscribed()) return;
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
}

/// ويدجت إعلان البانر السفلي (يختفي تلقائياً للمشتركين)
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
    if (await StorageService.isProSubscribed()) return;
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

/// شاشة وزر الاشتراك السنوي الفاخر (3 شهور مجاناً + إزالة الإعلانات)
class Gold3DAppLogo extends StatelessWidget {
  final String title;
  const Gold3DAppLogo({super.key, this.title = 'صيانة السيارة'});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // طبقة الإطار الذهبي البارز 3D (مطابق لأسلوب Pentivo)
        Text(
          title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.5
              ..shader = const LinearGradient(
                colors: [Color(0xFFFFE57F), Color(0xFFD4AF37), Color(0xFF8C6218)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ).createShader(const Rect.fromLTWH(0, 0, 200, 40)),
            shadows: const [
              Shadow(color: Color(0xAA000000), offset: Offset(0, 3), blurRadius: 6),
              Shadow(color: Color(0x55D4AF37), offset: Offset(0, 0), blurRadius: 12),
            ],
          ),
        ),
        // طبقة التعبئة الداكنة اللامعة بالداخل
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFF1F2430), Color(0xFF0D1017), Color(0xFF2B3140)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(bounds),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
