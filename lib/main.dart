import 'package:flutter/material.dart';
import 'package:portaldata/app.dart';
import 'package:portaldata/servis/audit_service.dart';
import 'package:portaldata/servis/pengingat_service.dart';
import 'package:portaldata/servis/peminjaman_service.dart';

Future<void> main() async {
  // Menjalankan inisialisasi binding dan storage sebelum aplikasi dibuka.
  WidgetsFlutterBinding.ensureInitialized();
  await PeminjamanService.instance.init();
  // Menyiapkan penyimpanan audit trail agar log aktivitas bisa dicatat.
  await AuditService.instance.init();
  // Menyiapkan notifikasi dan sinkronisasi jadwal awal saat app pertama kali berjalan.
  await PengingatService.instance.init();
  await PengingatService.instance.sinkronkanSemuaPengingat(
    PeminjamanService.instance.getAll(),
  );
  runApp(const MainApp());
}
