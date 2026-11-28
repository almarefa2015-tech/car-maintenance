import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';
import 'services/voice_alert_service.dart';
import 'services/maintenance_engine.dart';
import 'screens/home_screen.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await VoiceAlertService.init();
    await MaintenanceEngine.evaluateAllItems();
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VoiceAlertService.init();

  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  await Workmanager().registerPeriodicTask(
    "daily_car_maintenance_check",
    "evaluateMaintenance",
    frequency: const Duration(hours: 24),
  );

  runApp(const CarMaintenanceApp());
}

class CarMaintenanceApp extends StatelessWidget {
  const CarMaintenanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Car Care Pro',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D0D10),
        primaryColor: const Color(0xFFE50914),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914),
          secondary: Color(0xFFD4AF37),
          surface: Color(0xFF16161C),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D0D10),
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
