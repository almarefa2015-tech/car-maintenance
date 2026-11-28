import 'package:flutter/material.dart';
import '../models/maintenance_item.dart';
import '../services/storage_service.dart';
import '../services/maintenance_engine.dart';
import '../services/obd_service.dart';
import '../services/voice_alert_service.dart';
import '../services/rating_service.dart';
import 'diagnostic_wizard_screen.dart';
import 'obd_connect_sheet.dart';
import 'add_maintenance_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isPrecisionMode = false;
  bool _isAr = true;
  int _currentKm = 100000;
  int _simpleCalcOption = 0; // 0: ذكي، 1: تقديري، 2: GPS مستمر
  List<MaintenanceItem> _items = [];
  final ObdService _obdService = ObdService();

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
    final lang = await VoiceAlertService.getUserLanguageCode();
    final precision = await StorageService.isPrecisionMode();
    final km = await StorageService.getOdometer();
    final items = await StorageService.getMaintenanceItems();

    setState(() {
      _isAr = (lang == 'ar');
      _isPrecisionMode = precision;
      _currentKm = km;
      _items = items;
    });
  }

  Future<void> _updateOdometerDialog() async {
    final controller = TextEditingController(text: _currentKm.toString());
    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF16161C),
          title: Text(_isAr ? 'تحديث عداد الكيلومترات' : 'Update Odometer (km)'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: 'km',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
              onPressed: () async {
                final newKm = int.tryParse(controller.text);
                if (newKm != null && newKm >= _currentKm) {
                  await StorageService.setOdometer(newKm);
                  setState(() => _currentKm = newKm);
                  await MaintenanceEngine.evaluateAllItems(liveOdometerKm: newKm);
                }
                if (mounted) Navigator.pop(ctx);
              },
              child: Text(_isAr ? 'حفظ وفحص' : 'Save & Check', style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resetMaintenanceItem(MaintenanceItem item) async {
    setState(() {
      item.lastServiceKm = _currentKm;
      item.lastServiceDate = DateTime.now();
    });
    await StorageService.saveMaintenanceItems(_items);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFD4AF37),
        content: Text(
          _isAr ? 'تم تسجيل الصيانة وتجديد العداد!' : 'Maintenance recorded & reset!',
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
    );

    await RatingService.recordPositiveInteraction(context, triggerImmediately: true);
  }

  void _openAddMaintenanceSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF16161C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddMaintenanceSheet(
        currentKm: _currentKm,
        isAr: _isAr,
        onAdd: (newItem) async {
          setState(() => _items.add(newItem));
          await StorageService.saveMaintenanceItems(_items);
        },
      ),
    );
  }

  void _openObdConnectSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16161C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ObdConnectSheet(
        obdService: _obdService,
        isAr: _isAr,
        onConnected: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isAr ? 'مساعد صيانة السيارة' : 'Car Care Assistant',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: () => setState(() => _isAr = !_isAr),
              child: Text(
                _isAr ? 'EN' : 'عربي',
                style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFFD4AF37),
          onPressed: _openAddMaintenanceSheet,
          icon: const Icon(Icons.add, color: Colors.black),
          label: Text(
            _isAr ? 'إضافة صيانة' : 'Add Service',
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          children: [
            _buildModeSwitcher(),
            const SizedBox(height: 16),
            _isPrecisionMode ? _buildPrecisionDashboard() : _buildSimpleDashboard(),
            const SizedBox(height: 16),
            _buildDiagnosticBanner(),
            const SizedBox(height: 20),
            Text(
              _isAr ? 'جدول الصيانات الدورية (المسافة أو الوقت)' : 'Scheduled Maintenance (Km or Days)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
            ),
            const SizedBox(height: 10),
            ..._items.map((item) => _buildMaintenanceCard(item)),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF16161C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () async {
                await StorageService.setPrecisionMode(false);
                setState(() => _isPrecisionMode = false);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !_isPrecisionMode ? const Color(0xFFE50914) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    _isAr ? 'تحكم بسيط' : 'Simple Control',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                await StorageService.setPrecisionMode(true);
                setState(() => _isPrecisionMode = true);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _isPrecisionMode ? const Color(0xFFE50914) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    _isAr ? 'تحكم أدق (OBD)' : 'Precision (OBD)',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleDashboard() {
    final optionsAr = [
      'ذكي (GPS تلقائي عند ركوب السيارة)',
      'تقديري (بدون GPS - توفير كامل)',
      'GPS مستمر (يستهلك بطارية أعلى)',
    ];
    final optionsEn = [
      'Smart (Auto GPS on vehicle detection)',
      'Estimated (No GPS - 0% battery)',
      'Always-on GPS (Higher battery usage)',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16161C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_isAr ? 'عداد السيارة الحالي' : 'Current Odometer',
                      style: const TextStyle(color: Colors.white60, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('$_currentKm km',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD4AF37)),
                onPressed: _updateOdometerDialog,
                icon: const Icon(Icons.edit, color: Colors.black, size: 18),
                label: Text(_isAr ? 'تحديث' : 'Update',
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 24),
          Align(
            alignment: _isAr ? Alignment.centerRight : Alignment.centerLeft,
            child: Text(
              _isAr ? 'طريقة حساب الكيلومترات:' : 'Distance Calculation Method:',
              style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(3, (index) {
            return RadioListTile<int>(
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: const Color(0xFFE50914),
              value: index,
              groupValue: _simpleCalcOption,
              title: Text(_isAr ? optionsAr[index] : optionsEn[index],
                  style: const TextStyle(fontSize: 13, color: Colors.white)),
              onChanged: (val) => setState(() => _simpleCalcOption = val!),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPrecisionDashboard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16161C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE50914).withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isAr ? 'حالة كمبيوتر السيارة (OBD-II)' : 'Vehicle ECU Status (OBD-II)',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _obdService.isConnected ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _obdService.isConnected
                      ? (_isAr ? 'متصل' : 'Connected')
                      : (_isAr ? 'غير متصل' : 'Disconnected'),
                  style: TextStyle(
                    color: _obdService.isConnected ? Colors.greenAccent : Colors.redAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildSensorBox(
                  icon: Icons.thermostat,
                  label: _isAr ? 'حرارة المحرك' : 'Engine Temp',
                  value: '${_obdService.engineTempCelsius}°C',
                  isWarning: _obdService.engineTempCelsius >= 100,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSensorBox(
                  icon: Icons.local_gas_station,
                  label: _isAr ? 'نسبة البنزين' : 'Fuel Level',
                  value: '${_obdService.fuelLevelPercent}%',
                  isWarning: _obdService.fuelLevelPercent <= 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
                  onPressed: _openObdConnectSheet,
                  icon: const Icon(Icons.bluetooth_connected, color: Colors.white, size: 18),
                  label: Text(
                    _isAr ? 'اتصال بالقطعة' : 'Connect OBD',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD4AF37)),
                  ),
                  onPressed: () {
                    VoiceAlertService.triggerVoiceAlert(
                      id: 999,
                      titleAr: 'اختبار إنذار الحرارة',
                      titleEn: 'Temperature Alert Test',
                      bodyAr: 'تم اختبار الرنة والنطق الصوتي بنجاح.',
                      bodyEn: 'Chime and voice alert tested successfully.',
                      spokenAr: 'تحذير. درجة حرارة المحرك مرتفعة. يرجى فحص مستوى الماء.',
                      spokenEn: 'Warning. Engine temperature is high. Please check coolant level.',
                      isUrgent: true,
                    );
                  },
                  icon: const Icon(Icons.volume_up, color: Color(0xFFD4AF37), size: 18),
                  label: Text(
                    _isAr ? 'اختبار الصوت' : 'Test Voice',
                    style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSensorBox({
    required IconData icon,
    required String label,
    required String value,
    required bool isWarning,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isWarning ? const Color(0xFFE50914) : Colors.white10),
      ),
      child: Column(
        children: [
          Icon(icon, color: isWarning ? const Color(0xFFE50914) : const Color(0xFFD4AF37), size: 28),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isWarning ? const Color(0xFFE50914) : Colors.white,
              )),
        ],
      ),
    );
  }

  Widget _buildDiagnosticBanner() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DiagnosticWizardScreen(isAr: _isAr)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE50914), Color(0xFF8B0000)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.mic, color: Colors.white, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isAr ? 'المشخص الذكي للأعطال (تحدث أو اختر)' : 'Smart Fault Assistant (Speak or Select)',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isAr
                        ? 'اوصف صوت أو مشكلة السيارة لنحدد السبب والحل والتكلفة في بلدك'
                        : 'Describe your car issue to find cause, solution & local cost',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildMaintenanceCard(MaintenanceItem item) {
    final progress = item.calculateProgress(_currentKm);
    final remainingKm = (item.nextDueKm - _currentKm).clamp(0, 999999);
    final remainingDays = item.nextDueDate.difference(DateTime.now()).inDays.clamp(0, 999);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16161C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: progress >= 0.9 ? const Color(0xFFE50914) : Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _isAr ? item.name : item.spokenNameEn.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                ),
              ),
              TextButton(
                onPressed: () => _resetMaintenanceItem(item),
                child: Text(
                  _isAr ? 'تمت الصيانة ✓' : 'Done ✓',
                  style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress >= 0.85 ? const Color(0xFFE50914) : const Color(0xFFD4AF37),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isAr ? 'المتبقي: $remainingKm كم' : 'Left: $remainingKm km',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              Text(
                _isAr ? 'أو: $remainingDays يوم' : 'Or: $remainingDays days',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
