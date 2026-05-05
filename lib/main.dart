import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:enma_udec/screens/login_screen.dart';
import 'package:enma_udec/utils/app_theme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const WeatherMonitoringApp());
}

class WeatherMonitoringApp extends StatelessWidget {
  const WeatherMonitoringApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ENMA - Monitoreo Climático',
      theme: AppTheme.darkTheme(),
      debugShowCheckedModeBanner: false,
      home: LoginScreen(),
    );
  }
}
