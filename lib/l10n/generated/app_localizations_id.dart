// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Barangku Dipinjam';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get menuQuickTitle => 'Menu Cepat';

  @override
  String get menuQuickDesc => 'Akses fitur penting dari panel samping.';

  @override
  String get menuWaMassal => 'WA Massal';

  @override
  String get menuBackupJson => 'Backup JSON';

  @override
  String get menuRestoreJson => 'Restore JSON';

  @override
  String get menuExportCsv => 'Export CSV Bulan Ini';

  @override
  String get menuExportPdf => 'Export PDF Bulan Ini';

  @override
  String get menuAuditTrail => 'Lihat Audit Trail';

  @override
  String get menuLanguageTitle => 'Bahasa';

  @override
  String get menuLanguageSystem => 'Ikuti Sistem';

  @override
  String get menuLanguageId => 'Bahasa Indonesia';

  @override
  String get menuLanguageEn => 'English';

  @override
  String get borrowerSectionTitle => 'Peminjam';

  @override
  String get searchHint => 'Cari nama/barang/tanggal...';

  @override
  String get statusSemua => 'Semua';

  @override
  String get statusDipinjam => 'Dipinjam';

  @override
  String get statusDikembalikan => 'Dikembalikan';

  @override
  String get statusTerlambat => 'Terlambat';

  @override
  String get sortTerbaru => 'Terbaru';

  @override
  String get sortTempoTerdekat => 'Tempo terdekat';

  @override
  String get sortTempoTerjauh => 'Tempo terjauh';

  @override
  String get sortNamaAZ => 'Nama A-Z';

  @override
  String errorPrefix(Object message) {
    return 'Error: $message';
  }

  @override
  String get msgLoadFailed => 'Gagal memuat data peminjaman.';

  @override
  String get msgAddFailed => 'Gagal menambah data peminjaman.';

  @override
  String get msgEditFailed => 'Gagal memperbarui data peminjaman.';

  @override
  String get msgStatusFailed => 'Gagal memperbarui status peminjaman.';

  @override
  String get msgDeleteFailed => 'Gagal menghapus data peminjaman.';

  @override
  String get msgNoWaCandidate => 'Tidak ada kandidat reminder WA saat ini.';

  @override
  String msgWaMassalDone(int count) {
    return 'Reminder WA dibuka untuk $count peminjam.';
  }

  @override
  String get msgWaMassalFailed => 'Gagal menjalankan reminder WA massal.';

  @override
  String msgBackupDone(Object path) {
    return 'Backup tersimpan di: $path';
  }

  @override
  String get msgBackupFailed => 'Gagal membuat backup data.';

  @override
  String msgRestoreDone(int count) {
    return 'Restore berhasil: $count data dimuat.';
  }

  @override
  String get msgRestoreFailed => 'Gagal restore data backup.';

  @override
  String msgCsvDone(Object path) {
    return 'Laporan CSV tersimpan di: $path';
  }

  @override
  String get msgCsvFailed => 'Gagal export laporan CSV.';

  @override
  String msgPdfDone(Object path) {
    return 'Laporan PDF tersimpan di: $path';
  }

  @override
  String get msgPdfFailed => 'Gagal export laporan PDF.';

  @override
  String get auditTitle => 'Audit Trail';

  @override
  String get auditEmpty => 'Belum ada log aktivitas.';

  @override
  String get close => 'Tutup';

  @override
  String get emptyBorrowTitle => 'Belum ada data peminjaman';

  @override
  String get emptyBorrowDesc => 'Tekan tombol + untuk menambahkan data baru';

  @override
  String borrowDatePrefix(Object date) {
    return 'Pinjam: $date';
  }

  @override
  String returnDatePrefix(Object date) {
    return 'Kembalikan: $date';
  }

  @override
  String get returnDateNone => 'Kembalikan: -';

  @override
  String remainingTimePrefix(Object value) {
    return 'Sisa waktu: $value';
  }

  @override
  String get alreadyReturned => 'Sudah dikembalikan';

  @override
  String get invalidDateFormat => 'Format tanggal tidak valid';

  @override
  String get dueToday => 'Jatuh tempo hari ini';

  @override
  String daysRemaining(int count) {
    return '$count hari lagi';
  }

  @override
  String daysLate(int count) {
    return 'Terlambat $count hari';
  }

  @override
  String get contact => 'Hubungi';

  @override
  String get edit => 'Edit';

  @override
  String get waNumberMissing => 'Nomor WhatsApp peminjam belum diisi.';

  @override
  String get waUnavailable => 'WhatsApp tidak dapat dibuka di perangkat ini.';

  @override
  String get waOpenFailed => 'Gagal membuka WhatsApp.';
}
