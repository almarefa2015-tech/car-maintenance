import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import '../services/obd_service.dart';

class ObdConnectSheet extends StatefulWidget {
  final ObdService obdService;
  final bool isAr;
  final VoidCallback onConnected;

  const ObdConnectSheet({
    super.key,
    required this.obdService,
    required this.isAr,
    required this.onConnected,
  });

  @override
  State<ObdConnectSheet> createState() => _ObdConnectSheetState();
}

class _ObdConnectSheetState extends State<ObdConnectSheet> {
  List<BluetoothDevice> _devices = [];
  bool _isLoading = true;
  String? _connectingAddress;

  @override
  void initState() {
    super.initState();
    _fetchBondedDevices();
  }

  Future<void> _fetchBondedDevices() async {
    try {
      final bonded = await FlutterBluetoothSerial.instance.getBondedDevices();
      setState(() {
        _devices = bonded;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF16161C),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isAr ? 'اختر قطعة فحص السيارة (OBD-II)' : 'Select OBD-II Bluetooth Device',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
            ),
            const SizedBox(height: 8),
            Text(
              widget.isAr
                  ? 'تأكد من إقران القطعة من إعدادات بلوتوث الهاتف أولاً (الرمز غالباً 1234 أو 0000)'
                  : 'Pair the OBD device in phone Bluetooth settings first (PIN is usually 1234 or 0000)',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const CircularProgressIndicator(color: Color(0xFFE50914))
            else if (_devices.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  widget.isAr ? 'لا توجد أجهزة بلوتوث مقترنة' : 'No paired Bluetooth devices found',
                  style: const TextStyle(color: Colors.white54),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _devices.length,
                  itemBuilder: (ctx, i) {
                    final dev = _devices[i];
                    final isConnecting = _connectingAddress == dev.address;
                    return ListTile(
                      leading: const Icon(Icons.bluetooth, color: Color(0xFFD4AF37)),
                      title: Text(dev.name ?? 'OBD Device', style: const TextStyle(color: Colors.white)),
                      subtitle: Text(dev.address, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                      trailing: isConnecting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
                              onPressed: () async {
                                setState(() => _connectingAddress = dev.address);
                                final ok = await widget.obdService.connectToObd(dev.address, widget.onConnected);
                                if (mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(ok
                                          ? (widget.isAr ? 'تم الاتصال بكمبيوتر السيارة بنجاح!' : 'Connected to Vehicle ECU!')
                                          : (widget.isAr ? 'فشل الاتصال بالقطعة، تأكد من تشغيل السيارة' : 'Connection failed, ensure ignition is ON')),
                                    ),
                                  );
                                }
                              },
                              child: Text(widget.isAr ? 'اتصال' : 'Connect', style: const TextStyle(color: Colors.white)),
                            ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
