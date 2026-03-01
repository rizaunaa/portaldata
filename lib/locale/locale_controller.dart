import 'package:flutter/material.dart';

class LocaleController extends ChangeNotifier {
  Locale? _locale;

  // Mengembalikan locale aktif aplikasi; null berarti mengikuti bahasa sistem.
  Locale? get locale => _locale;

  // Mengubah locale aktif lalu memberi tahu UI agar teks terlokalisasi ikut diperbarui.
  void setLocale(Locale? value) {
    _locale = value;
    notifyListeners();
  }
}
