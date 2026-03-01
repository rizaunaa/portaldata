import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:portaldata/display/peminjaman.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class PengingatService {
  PengingatService._();

  static final PengingatService instance = PengingatService._();

  static const String _channelId = 'pengingat_peminjaman';
  static const String _channelName = 'Pengingat Peminjaman';
  static const String _channelDescription =
      'Notifikasi pengingat peminjaman untuk H-1 dan hari H.';
  // Menyimpan daftar hari keterlambatan yang akan diberikan notifikasi lanjutan.
  static const List<int> _hariKeterlambatan = [1, 3, 7];

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _sudahInisialisasi = false;

  // Memetakan nama bulan Indonesia/umum agar tanggal dari form dapat diparse.
  static const Map<String, int> _monthMap = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'mei': 5,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'agu': 8,
    'aug': 8,
    'sep': 9,
    'okt': 10,
    'oct': 10,
    'nov': 11,
    'des': 12,
    'dec': 12,
  };

  // Menginisialisasi plugin notifikasi lokal dan zona waktu perangkat.
  Future<void> init() async {
    // Menghindari inisialisasi ulang agar plugin tetap stabil sepanjang sesi app.
    if (_sudahInisialisasi) return;

    // Menyiapkan konfigurasi notifikasi untuk Android dan iOS.
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings();
    const windowsSettings = WindowsInitializationSettings(
      appName: 'Barangku Dipinjam',
      appUserModelId: 'com.example.portaldata',
      guid: 'e9f5d3e4-2cf7-4f8f-a1be-3a8d7c4e9b11',
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      windows: windowsSettings,
    );
    await _plugin.initialize(initSettings);

    // Meminta izin notifikasi agar pengingat bisa tampil di perangkat.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    // Menyiapkan timezone lokal supaya jadwal H-1/H tepat sesuai waktu perangkat.
    tz.initializeTimeZones();
    final timezoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneName));

    _sudahInisialisasi = true;
  }

  // Menyinkronkan seluruh pengingat berdasarkan data item terbaru dari storage.
  Future<void> sinkronkanSemuaPengingat(List<PeminjamanItem> items) async {
    // Memastikan inisialisasi selesai sebelum operasi jadwal dijalankan.
    await init();

    // Menghapus semua jadwal lama agar tidak ada notifikasi ganda atau data usang.
    await _plugin.cancelAll();

    // Menjadwalkan ulang pengingat tiap item aktif yang masih dipinjam.
    for (final item in items) {
      await jadwalkanPengingatUntukItem(item);
    }
  }

  // Menjadwalkan pengingat H-1 dan hari H untuk satu item peminjaman.
  Future<void> jadwalkanPengingatUntukItem(PeminjamanItem item) async {
    // Memastikan service siap agar pemanggilan dari berbagai alur tetap aman.
    await init();

    // Membersihkan jadwal lama milik item ini sebelum menjadwalkan ulang.
    await batalkanPengingatUntukItem(item);

    // Mengabaikan item yang sudah selesai dikembalikan.
    if (item.sudahDikembalikan) return;

    // Mengabaikan item yang belum punya tanggal pengembalian.
    if (!item.punyaTanggalPengembalian) return;

    // Mengubah tanggal teks menjadi objek tanggal agar dapat dihitung waktunya.
    final tanggalKembali = _parseTanggalLokal(item.tanggalPengembalian);
    if (tanggalKembali == null) return;

    // Menetapkan jam notifikasi pada pukul 08:00 waktu lokal.
    final hariH = DateTime(
      tanggalKembali.year,
      tanggalKembali.month,
      tanggalKembali.day,
      8,
      0,
    );
    final hMinusSatu = hariH.subtract(const Duration(days: 1));

    // Menjadwalkan notifikasi H-1 jika waktunya masih di masa depan.
    await _jadwalkanJikaMasihMasaDepan(
      id: _idNotifHMinusSatu(item),
      waktu: hMinusSatu,
      title: 'Pengingat H-1',
      body:
          '${item.nama}, besok jadwal pengembalian "${item.barang}" (${item.tanggalPengembalian}).',
    );

    // Menjadwalkan notifikasi hari H jika waktunya masih di masa depan.
    await _jadwalkanJikaMasihMasaDepan(
      id: _idNotifHariH(item),
      waktu: hariH,
      title: 'Pengingat Hari H',
      body:
          '${item.nama}, hari ini jadwal pengembalian "${item.barang}" (${item.tanggalPengembalian}).',
    );

    // Menjadwalkan notifikasi lanjutan saat item belum dikembalikan setelah melewati jatuh tempo.
    for (final hari in _hariKeterlambatan) {
      await _jadwalkanJikaMasihMasaDepan(
        id: _idNotifTerlambat(item, hari),
        waktu: hariH.add(Duration(days: hari)),
        title: 'Pengingat Terlambat H+$hari',
        body:
            '${item.nama}, peminjaman "${item.barang}" sudah terlambat $hari hari. Mohon segera dikembalikan.',
      );
    }
  }

  // Membatalkan seluruh notifikasi milik satu item (H-1 dan hari H).
  Future<void> batalkanPengingatUntukItem(PeminjamanItem item) async {
    // Memastikan plugin siap sebelum melakukan cancel.
    await init();
    await _plugin.cancel(_idNotifHMinusSatu(item));
    await _plugin.cancel(_idNotifHariH(item));
    // Membatalkan semua pengingat keterlambatan agar tidak ada notifikasi lanjutan yang tersisa.
    for (final hari in _hariKeterlambatan) {
      await _plugin.cancel(_idNotifTerlambat(item, hari));
    }
  }

  // Menjadwalkan notifikasi hanya jika waktu target belum lewat.
  Future<void> _jadwalkanJikaMasihMasaDepan({
    required int id,
    required DateTime waktu,
    required String title,
    required String body,
  }) async {
    // Mencegah notifikasi dijadwalkan ke waktu lampau.
    if (!waktu.isAfter(DateTime.now())) return;

    // Menyusun detail channel notifikasi agar tampil konsisten di Android/iOS.
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    // Menjadwalkan notifikasi pada waktu lokal perangkat.
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(waktu, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // Mengonversi format tanggal `dd MMM yyyy` menjadi DateTime.
  DateTime? _parseTanggalLokal(String value) {
    // Memisahkan komponen tanggal agar hari/bulan/tahun bisa dipetakan.
    final bagian = value.trim().split(RegExp(r'\s+'));
    if (bagian.length != 3) return null;

    // Mengubah komponen teks ke angka dan memvalidasi hasilnya.
    final hari = int.tryParse(bagian[0]);
    final bulan = _monthMap[bagian[1].toLowerCase()];
    final tahun = int.tryParse(bagian[2]);
    if (hari == null || bulan == null || tahun == null) return null;

    return DateTime(tahun, bulan, hari);
  }

  // Menghasilkan ID dasar notifikasi yang stabil dari identitas item.
  int _idDasar(PeminjamanItem item) {
    // Memprioritaskan hiveKey agar ID konsisten meskipun isi item diedit.
    final sumber = item.hiveKey?.toString() ?? '${item.nama}-${item.tanggal}';
    // Menjaga rentang ID tetap aman untuk implementasi plugin lintas platform.
    return sumber.hashCode.abs() % 10000000;
  }

  // Menghasilkan ID notifikasi khusus untuk pengingat H-1.
  int _idNotifHMinusSatu(PeminjamanItem item) {
    return _idDasar(item) * 10 + 1;
  }

  // Menghasilkan ID notifikasi khusus untuk pengingat hari H.
  int _idNotifHariH(PeminjamanItem item) {
    return _idDasar(item) * 10 + 2;
  }

  // Menghasilkan ID notifikasi untuk pengingat keterlambatan berdasarkan jumlah hari.
  int _idNotifTerlambat(PeminjamanItem item, int hari) {
    return _idDasar(item) * 100 + (10 + hari);
  }
}
