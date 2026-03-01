import 'package:flutter/material.dart';
import 'package:portaldata/display/home/home_page.dart';
import 'package:portaldata/splash.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  // Membangun root aplikasi Material dengan tema utama.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        scaffoldBackgroundColor: const Color(0xFFF3F5F9),
        useMaterial3: true,
      ),
      home: const SplashGate(child: HomePage()),
    );
  }
}
