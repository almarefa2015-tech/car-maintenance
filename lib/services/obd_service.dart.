import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'voice_alert_service.dart';

class ObdService {
  BluetoothConnection? _connection;
  Timer? _pollingTimer;

  int engineTempCelsius = 90;
  int fuelLevelPercent = 50;
  bool isConnected = false;

  bool _tempAlertTriggered = false;
  bool _fuelAlertTriggered = false;

  Future<bool> connectToObd(String deviceAddress, Function() onDataUpdated) async {
    try {
      _connection = await BluetoothConnection.toAddress(deviceAddress);
      isConnected = true;

      _sendCommand("ATZ");
      await Future.delayed(const Duration(milliseconds: 500));
      _sendCommand("ATE0");

      _connection!.input!.listen((Uint8List data) {
        final response = ascii.decode(data).trim();
        _parseObdResponse(response, onDataUpdated);
      }).onDone(() {
        isConnected = false;
        _pollingTimer?.cancel();
        onDataUpdated();
      });

      _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (!isConnected) return;
        _sendCommand("0105");
        Future.delayed(const Duration(milliseconds: 800), () {
          _sendCommand("012F");
        });
      });

      return true;
    } catch (e) {
      isConnected = false;
      return false;
    }
  }

  void _sendCommand(String cmd) {
    if (_connection != null && _connection!.isConnected) {
      _connection!.output.add(Uint8List.fromList(utf8.encode("$cmd\r")));
    }
  }

  void _parseObdResponse(String raw, Function() onDataUpdated) {
    final clean = raw.replaceAll(' ', '').toUpperCase();

    if (clean.contains("4105") && clean.length >= 6) {
      final hexTemp = clean.substring(clean.indexOf("4105") + 4, clean.indexOf("4105") + 6);
      final val = int.tryParse(hexTemp, radix: 16);
      if (val != null) {
        engineTempCelsius = val - 40;
        _checkEngineTemperature();
      }
    }

    if (clean.contains("412F") && clean.length >= 6) {
      final hexFuel = clean.substring(clean.indexOf("412F") + 4, clean.indexOf("412F") + 6);
      final val = int.tryParse(hexFuel, radix: 16);
      if (val != null) {
        fuelLevelPercent = ((val * 100) / 255).round();
        _checkFuelLevel();
      }
    }

    onDataUpdated();
  }

  void _checkEngineTemperature() {
    if (engineTempCelsius >= 102 && !_tempAlertTriggered) {
      _tempAlertTriggered = true;
      VoiceAlertService.triggerVoiceAlert(
        id: 911,
        titleAr: 'تحذير خطير: حرارة المحرك مرتفعة ($engineTempCelsius°C)!',
        titleEn: 'Critical Warning: High Engine Temp ($engineTempCelsius°C)!',
        bodyAr: 'توقف فوراً وافحص ماء الرديتر والمراوح.',
        bodyEn: 'Pull over safely and check coolant level and fans.',
        spokenAr:
            'تحذير خطير! درجة حرارة المحرك مرتفعة ووصلت إلى $engineTempCelsius درجة. يرجى التوقف فوراً.',
        spokenEn:
            'Critical warning! Engine temperature is high at $engineTempCelsius degrees. Please pull over immediately.',
        isUrgent: true,
      );
    } else if (engineTempCelsius < 96) {
      _tempAlertTriggered = false;
    }
  }

  void _checkFuelLevel() {
    if (fuelLevelPercent <= 15 && !_fuelAlertTriggered) {
      _fuelAlertTriggered = true;
      VoiceAlertService.triggerVoiceAlert(
        id: 202,
        titleAr: 'تنبيه الوقود: البنزين قرب يخلص ($fuelLevelPercent%)',
        titleEn: 'Low Fuel Alert ($fuelLevelPercent% remaining)',
        bodyAr: 'يرجى التزود بالوقود في أقرب محطة.',
        bodyEn: 'Please refuel at the nearest station.',
        spokenAr:
            'تنبيه الوقود. مستوى البنزين منخفض ومتبقي $fuelLevelPercent بالمئة فقط.',
        spokenEn:
            'Low fuel alert. Fuel level is down to $fuelLevelPercent percent.',
        isUrgent: false,
      );
    } else if (fuelLevelPercent > 20) {
      _fuelAlertTriggered = false;
    }
  }

  void disconnect() {
    _pollingTimer?.cancel();
    _connection?.dispose();
    isConnected = false;
  }
}
