import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:portaldata/display/home/home_page.dart';
import 'package:portaldata/l10n/generated/app_localizations.dart';
import 'package:portaldata/locale/locale_controller.dart';
import 'package:portaldata/splash.dart';

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  // Menyimpan locale aktif agar bisa diganti dari menu bahasa kapan saja.
  final LocaleController _localeController = LocaleController();

  // Melepas controller locale saat widget root dihancurkan.
  @override
  void dispose() {
    _localeController.dispose();
    super.dispose();
  }

  // Membangun root aplikasi Material dengan tema utama.
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _localeController,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: _localeController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
            ),
            scaffoldBackgroundColor: const Color(0xFFF3F5F9),
            useMaterial3: true,
          ),
          home: SplashGate(
            child: HomePage(
              currentLocale: _localeController.locale,
              onChangeLocale: _localeController.setLocale,
            ),
          ),
        );
      },
    );
  }
}
