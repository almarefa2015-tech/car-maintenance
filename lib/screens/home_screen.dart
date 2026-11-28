import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/maintenance_item.dart';
import '../services/storage_service.dart';
import '../services/maintenance_engine.dart';
import '../services/obd_service.dart';
import '../services/voice_alert_service.dart';
import '../services/rating_service.dart';
import '../services/monetization_service.dart';
import '../widgets/luxury_3d_widgets.dart';
import 'diagnostic_wizard_screen.dart';
import 'obd_connect_sheet.dart';
import 'add_maintenance_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  String _langMode = 'auto';
  bool _isAr = true;
  bool _isScanningOdometer = false;
  bool _soundEnabled = true;
  bool _dismissedUrgentBanner = false;
  int _currentKm = 100000;
  List _items = [];
  List _historyLogs = [];

  final ObdService _obdService = ObdService();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _obdService.disconnect();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = await VoiceAlertService.getUserLanguageCode();
    final km = await StorageService.getOdometer();
    final items = await StorageService.getMaintenanceItems();
    final historyRaw = prefs.getString('service_history_logs');

    setState(() {
      _isAr = (lang == 'ar');
      _currentKm = km;
      _items = items;
      if (historyRaw != null) {
        _historyLogs = List.from(jsonDecode(historyRaw));
      }
    });
  }

  Future<void> _saveHistoryLog(MaintenanceItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final dateStr = '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
    _historyLogs.insert(0, {
      'nameAr': item.name,
      'nameEn': item.spokenNameEn,
      'km': _currentKm,
      'date': dateStr,
    });
    await prefs.setString('service_history_logs', jsonEncode(_historyLogs));
  }

  Future<void> _openObdTabOrPaywall() async {
    final allowed = await StorageService.canUseObdFeatures();
    if (!mounted) return;
    if (allowed) {
      setState(() => _selectedTab = 1);
    } else {
      await MonetizationService.showPlansSheet(context, obdRequired: true);
    }
  }

  Future<void> _scanOdometerFromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return;

      setState(() => _isScanningOdometer = true);

      final inputImage = InputImage.fromFilePath(photo.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      final RegExp numRegex = RegExp(r'\d{3,7}');
      int? detectedKm;

      for (TextBlock block in recognizedText.blocks) {
        final cleaned = block.text.replaceAll(',', '').replaceAll(' ', '');
        final match = numRegex.firstMatch(cleaned);
        if (match != null) {
          final parsed = int.tryParse(match.group(0)!);
          if (parsed != null && parsed >= _currentKm) {
            detectedKm = parsed;
            break;
          }
        }
      }

      setState(() => _isScanningOdometer = false);
      if (!mounted) return;
      _updateOdometerDialog(initialDetectedKm: detectedKm);
    } catch (e) {
      setState(() => _isScanningOdometer = false);
      if (mounted) _updateOdometerDialog();
    }
  }

  Future<void> _updateOdometerDialog({int? initialDetectedKm}) async {
    final controller = TextEditingController(
      text: (initialDetectedKm ?? _currentKm).toString(),
    );
    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: LuxuryColors.cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: LuxuryColors.gold, width: 1.2),
          ),
          title: Text(
            initialDetectedKm != null
                ? (_isAr ? 'تمت قراءة العداد بالكاميرا 📷' : 'Odometer Detected 📷')
                : (_isAr ? 'ضبط عداد الكيلومترات' : 'Set Odometer (km)'),
            style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              suffixText: _isAr ? 'كم' : 'km',
              suffixStyle: const TextStyle(color: LuxuryColors.gold),
              filled: true,
              fillColor: LuxuryColors.cardInner,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: LuxuryColors.gold.withOpacity(0.4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: LuxuryColors.gold),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: Colors.white54)),
            ),
            GoldButton3D(
              label: _isAr ? 'حفظ العداد' : 'Save',
              onTap: () async {
                final newKm = int.tryParse(controller.text);
                if (newKm != null && newKm >= _currentKm) {
                  await StorageService.setOdometer(newKm);
                  setState(() {
                    _currentKm = newKm;
                    _dismissedUrgentBanner = false;
                  });
                  await MaintenanceEngine.evaluateAllItems(liveOdometerKm: newKm);
                  await MonetizationService.showInterstitialIfEligible();
                }
                if (mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resetMaintenanceItem(MaintenanceItem item) async {
    await _saveHistoryLog(item);
    setState(() {
      item.lastServiceKm = _currentKm;
      item.lastServiceDate = DateTime.now();
      _dismissedUrgentBanner = false;
    });
    await StorageService.saveMaintenanceItems(_items.cast<MaintenanceItem>());
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: LuxuryColors.gold,
        content: Text(
          _isAr ? 'تم تسجيل الصيانة وإضافتها للسجل!' : 'Service completed & logged!',
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
    );

    await MonetizationService.showInterstitialIfEligible();
    if (!mounted) return;
    await RatingService.recordPositiveInteraction(context, triggerImmediately: true);
  }

  void _showDarkLanguageSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: LuxuryColors.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: LuxuryColors.gold, width: 1),
      ),
      builder: (ctx) => Directionality(
        textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isAr ? 'اختر لغة التطبيق' : 'Select App Language',
                style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              _buildLangOption('auto', _isAr ? '🌐 تلقائي (حسب الهاتف)' : '🌐 Auto (Device)'),
              _buildLangOption('ar', '🇸🇦 العربية'),
              _buildLangOption('en', '🇺🇸 English'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLangOption(String code, String title) {
    final selected = _langMode == code;
    return ListTile(
      title: Text(title, style: TextStyle(color: selected ? LuxuryColors.goldBright : Colors.white)),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? LuxuryColors.gold : Colors.white38,
      ),
      onTap: () {
        setState(() {
          _langMode = code;
          if (code == 'ar') _isAr = true;
          if (code == 'en') _isAr = false;
        });
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final typedItems = _items.cast<MaintenanceItem>();
    final urgentItems = typedItems.where((i) => i.calculateProgress(_currentKm) >= 0.9).toList();

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: LuxuryColors.bgDark,
        bottomNavigationBar: const SafeArea(child: ProBannerAdWidget()),
        floatingActionButton: FloatingActionButton(
          backgroundColor: LuxuryColors.gold,
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: LuxuryColors.cardDark,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              builder: (_) => AddMaintenanceSheet(
                currentKm: _currentKm,
                isAr: _isAr,
                onAdd: (newItem) async {
                  setState(() => _items.add(newItem));
                  await StorageService.saveMaintenanceItems(_items.cast<MaintenanceItem>());
                },
              ),
            );
          },
          child: const Icon(Icons.add, color: Colors.black, size: 28),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 85),
            children: [
              _buildLuxuryHeader(),
              const SizedBox(height: 14),
              _buildTopTabsAndControls(urgentItems.length),
              const SizedBox(height: 16),
              _buildOdometer3DPanel(),
              const SizedBox(height: 14),
              if (urgentItems.isNotEmpty && !_dismissedUrgentBanner && _selectedTab == 0)
                _buildUrgentRedAlertCard(urgentItems.first),
              _buildSmartFaultAssistantBanner(),
              const SizedBox(height: 16),
              if (_selectedTab == 0) ...typedItems.map((item) => _buildMaintenance3DCard(item)),
              if (_selectedTab == 1) _buildObd3DPanel(),
              if (_selectedTab == 2) _buildHistory3DPanel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLuxuryHeader() {
    return Row(
      children: [
        DarkPill3D(
          padding: const EdgeInsets.all(10),
          child: const Icon(Icons.directions_car_filled, color: LuxuryColors.goldBright, size: 26),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Gold3DAppLogo(
                title: _isAr ? 'صيانة السيارة' : 'Car Maintenance',
              ),
              const SizedBox(height: 2),
              Text(
                _isAr
                    ? 'قراءة العداد بالكاميرا وربط OBD-II وإنذار صوتي'
                    : 'Camera Odometer Scan, OBD-II & Voice Alerts',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        DarkPill3D(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          onTap: () => MonetizationService.showPlansSheet(context),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.workspace_premium, color: LuxuryColors.goldBright, size: 18),
              const SizedBox(width: 4),
              Text(
                _isAr ? 'الباقات' : 'Pro',
                style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTopTabsAndControls(int urgentCount) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DarkPill3D(
                isActiveRed: _selectedTab == 0,
                onTap: () => setState(() => _selectedTab = 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isAr ? 'الصيانات' : 'Services',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    if (urgentCount > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$urgentCount', style: const TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DarkPill3D(
                isActiveRed: _selectedTab == 1,
                onTap: _openObdTabOrPaywall,
                child: Center(
                  child: Text(
                    _isAr ? 'نظام OBD-II' : 'OBD-II Live',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DarkPill3D(
                isActiveRed: _selectedTab == 2,
                onTap: () => setState(() => _selectedTab = 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isAr ? 'السجل' : 'History',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${_historyLogs.length}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: GoldButton3D(
                icon: Icons.camera_alt_rounded,
                label: _isScanningOdometer
                    ? (_isAr ? 'جاري قراءة العداد...' : 'Scanning...')
                    : (_isAr ? 'تصوير العداد بالكاميرا' : 'Scan Odometer Photo'),
                onTap: _isScanningOdometer ? null : _scanOdometerFromCamera,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: DarkPill3D(
                onTap: _showDarkLanguageSheet,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.language, color: Colors.lightBlueAccent, size: 17),
                    const SizedBox(width: 6),
                    Text(
                      _isAr ? 'تلقائي' : 'Auto',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOdometer3DPanel() {
    return Card3D(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
            decoration: BoxDecoration(
              color: LuxuryColors.cardInner,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: LuxuryColors.gold.withOpacity(0.25)),
            ),
            child: Column(
              children: [
                Text(
                  _isAr ? 'عداد السيارة الذكي' : 'Smart Vehicle Odometer',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$_currentKm.0',
                      style: TextStyle(
                        color: LuxuryColors.goldBright,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(color: LuxuryColors.gold.withOpacity(0.55), blurRadius: 18),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isAr ? 'كم' : 'km',
                      style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DarkPill3D(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: _obdService.isConnected ? LuxuryColors.emerald : LuxuryColors.gold,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_obdService.isConnected ? LuxuryColors.emerald : LuxuryColors.gold)
                                  .withOpacity(0.8),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _obdService.isConnected
                            ? (_isAr ? 'متصل بكمبيوتر السيارة OBD-II' : 'Connected to OBD-II ECU')
                            : (_isAr ? 'وضع التوفير (بدون استهلاك GPS)' : 'Eco Mode (0% GPS Battery)'),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DarkPill3D(
                  onTap: () => setState(() => _soundEnabled = !_soundEnabled),
                  child: Center(
                    child: Text(
                      _soundEnabled
                          ? (_isAr ? 'الصوت: مفعل' : 'Voice: ON')
                          : (_isAr ? 'الصوت: صامت' : 'Voice: OFF'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DarkPill3D(
                  onTap: _openObdTabOrPaywall,
                  child: Center(
                    child: Text(
                      _obdService.isConnected
                          ? (_isAr ? 'OBD متصل ✓' : 'OBD Connected ✓')
                          : (_isAr ? 'ربط قطعة OBD' : 'Connect OBD'),
                      style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              GoldButton3D(
                label: _isAr ? 'ضبط العداد' : 'Set Km',
                onTap: () => _updateOdometerDialog(),
              ),
              const SizedBox(width: 8),
              DarkPill3D(
                onTap: () {
                  VoiceAlertService.triggerVoiceAlert(
                    id: 999,
                    titleAr: 'اختبار الإنذار الصوتي',
                    titleEn: 'Voice Alert Test',
                    bodyAr: 'نظام التنبيه الصوتي والرنة يعملان بنجاح.',
                    bodyEn: 'Voice alert and chime are working properly.',
                    spokenAr: 'تنبيه صيانة السيارة. يرجى فحص زيت المحرك ومستوى المياه.',
                    spokenEn: 'Car maintenance alert. Please check engine oil and coolant level.',
                    isUrgent: true,
                  );
                },
                child: Text(
                  _isAr ? 'اختبار الإنذار' : 'Test Alert',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RedButton3D(
                  label: _isAr ? 'تجربة +250 كم' : '+250 km Test',
                  onTap: () async {
                    final next = _currentKm + 250;
                    await StorageService.setOdometer(next);
                    setState(() {
                      _currentKm = next;
                      _dismissedUrgentBanner = false;
                    });
                    await MaintenanceEngine.evaluateAllItems(liveOdometerKm: next);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUrgentRedAlertCard(MaintenanceItem item) {
    final overdueKm = (_currentKm - item.nextDueKm).clamp(0, 999999);
    return Card3D(
      isAlert: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DarkPill3D(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                onTap: () => setState(() => _dismissedUrgentBanner = true),
                child: Text(_isAr ? 'إغلاق' : 'Dismiss', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: LuxuryColors.crimson.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LuxuryColors.crimson),
                ),
                child: Text(
                  _isAr ? 'تنبيه صيانة عاجل' : 'Urgent Service Alert',
                  style: const TextStyle(color: Color(0xFFFF7A82), fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _isAr ? item.name : item.spokenNameEn.toUpperCase(),
            style: const TextStyle(color: LuxuryColors.goldBright, fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            _isAr
                ? 'تجاوزت الموعد بـ $overdueKm كم — العداد الحالي $_currentKm.0 كم'
                : 'Overdue by $overdueKm km — Current $_currentKm.0 km',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 14),
          GoldButton3D(
            label: _isAr ? 'تمت الصيانة الآن' : 'Service Done Now',
            onTap: () => _resetMaintenanceItem(item),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartFaultAssistantBanner() {
    return GestureDetector(
      onTap: () async {
        final allowed = await StorageService.canUseObdFeatures();
        if (!mounted) return;
        if (!allowed) {
          await MonetizationService.showPlansSheet(context, obdRequired: true);
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DiagnosticWizardScreen(isAr: _isAr)),
        );
      },
      child: Card3D(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: LuxuryColors.crimson.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: LuxuryColors.crimson),
              ),
              child: const Icon(Icons.mic, color: Color(0xFFFF6B73), size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isAr ? 'المشخص الذكي للأعطال (تحدث أو اختر)' : 'Smart Fault Assistant (Voice & Guide)',
                    style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _isAr
                        ? 'اوصف صوت أو مشكلة السيارة لمعرفة السبب والحل والتكلفة في بلدك'
                        : 'Describe any issue to get cause, solution & local cost',
                    style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: LuxuryColors.gold, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMaintenance3DCard(MaintenanceItem item) {
    final progress = item.calculateProgress(_currentKm);
    final percent = (progress * 100).round().clamp(0, 100);
    final remainingKm = (item.nextDueKm - _currentKm).clamp(0, 999999);
    final isWarning = progress >= 0.85;

    return Card3D(
      isAlert: progress >= 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _isAr ? item.name : item.spokenNameEn.toUpperCase(),
                  style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: LuxuryColors.cardInner,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: LuxuryColors.gold.withOpacity(0.35)),
                ),
                child: Text(
                  _isAr ? 'متبقي $remainingKm كم' : '$remainingKm km left',
                  style: TextStyle(
                    color: isWarning ? const Color(0xFFFF6B73) : LuxuryColors.emerald,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: LuxuryColors.cardInner,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation(
                  isWarning ? LuxuryColors.crimson : LuxuryColors.emerald,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isAr ? 'آخر صيانة عند: ${item.lastServiceKm} كم' : 'Last service: ${item.lastServiceKm} km',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              Text(
                _isAr ? 'نسبة الاستهلاك: $percent%' : 'Wear: $percent%',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
          const Divider(color: Colors.white10, height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(_isAr ? 'الإنذار كل (كم): ' : 'Every: ',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: LuxuryColors.cardInner,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: LuxuryColors.gold.withOpacity(0.4)),
                    ),
                    child: Text('${item.intervalKm}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
              GoldButton3D(
                label: _isAr ? 'تمت الصيانة' : 'Done',
                onTap: () => _resetMaintenanceItem(item),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildObd3DPanel() {
    return Card3D(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isAr ? 'نظام المراقبة الحية (OBD-II)' : 'Live Vehicle ECU Monitor (OBD-II)',
            style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            _isAr
                ? 'مراقبة حرارة المحرك ونسبة البنزين مباشرة من كمبيوتر السيارة مع إنذار صوتي فوري.'
                : 'Real-time engine coolant temperature & fuel level with instant voice alerts.',
            style: const TextStyle(color: Colors.white60, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: LuxuryColors.cardInner,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: LuxuryColors.gold.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.thermostat, color: LuxuryColors.goldBright, size: 30),
                      const SizedBox(height: 6),
                      Text(_isAr ? 'حرارة المحرك' : 'Engine Temp',
                          style: const TextStyle(color: Colors.white60, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('${_obdService.engineTempCelsius}°C',
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: LuxuryColors.cardInner,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: LuxuryColors.gold.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.local_gas_station, color: LuxuryColors.emerald, size: 30),
                      const SizedBox(height: 6),
                      Text(_isAr ? 'مستوى البنزين' : 'Fuel Level',
                          style: const TextStyle(color: Colors.white60, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('${_obdService.fuelLevelPercent}%',
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GoldButton3D(
            icon: Icons.bluetooth_connected,
            label: _isAr ? 'اختيار قطعة فحص السيارة والاتصال' : 'Select & Connect OBD-II Device',
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: LuxuryColors.cardDark,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => ObdConnectSheet(
                  obdService: _obdService,
                  isAr: _isAr,
                  onConnected: () {
                    if (mounted) setState(() {});
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHistory3DPanel() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _isAr ? 'سجل الصيانات المنجزة' : 'Completed Services Log',
              style: const TextStyle(color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 17),
            ),
            if (_historyLogs.isNotEmpty)
              DarkPill3D(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('service_history_logs');
                  setState(() => _historyLogs.clear());
                },
                child: Text(
                  _isAr ? 'مسح السجل' : 'Clear Log',
                  style: const TextStyle(color: Color(0xFFFF7A82), fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_historyLogs.isEmpty)
          Card3D(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _isAr ? 'لا توجد صيانات مسجلة بعد' : 'No completed services logged yet',
                  style: const TextStyle(color: Colors.white54),
                ),
              ),
            ),
          )
        else
          ..._historyLogs.map((log) => Card3D(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isAr ? log['nameAr'] : log['nameEn'],
                            style: const TextStyle(
                                color: LuxuryColors.goldBright, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isAr ? 'تمت عند قراءة عداد: ${log['km']}.0 كم' : 'Done at odometer: ${log['km']}.0 km',
                            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: LuxuryColors.cardInner,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: LuxuryColors.gold.withOpacity(0.35)),
                      ),
                      child: Text(
                        log['date'],
                        style: const TextStyle(color: LuxuryColors.emerald, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}
