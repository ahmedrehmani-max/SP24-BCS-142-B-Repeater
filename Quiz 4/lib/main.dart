// CSC303 - Mobile Application Development
// Quiz No. 4 (CLO-3): Brick Breaker - Ball Shooting Game

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/audio_service.dart';
import 'state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await AudioService.instance.init();
  final settings = SettingsController();
  await settings.load();

  runApp(
    ChangeNotifierProvider<SettingsController>.value(
      value: settings,
      child: const BrickBreakerApp(),
    ),
  );
}

class BrickBreakerApp extends StatelessWidget {
  const BrickBreakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Brick Breaker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0A0E22),
      ),
      home: const HomeScreen(),
    );
  }
}
