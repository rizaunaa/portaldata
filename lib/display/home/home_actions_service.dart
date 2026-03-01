import 'package:portaldata/display/home/home_controller.dart';
import 'package:portaldata/display/peminjaman.dart';
import 'package:portaldata/servis/audit_service.dart';
import 'package:portaldata/servis/backup_laporan_service.dart';
import 'package:portaldata/servis/pengingat_service.dart';
import 'package:portaldata/servis/peminjaman_service.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeActionsService {
  HomeActionsService({
    PeminjamanService? peminjamanService,
    PengingatService? pengingatService,
    AuditService? auditService,
    BackupLaporanService? backupLaporanService,
  }) : _peminjamanService = peminjamanService ?? PeminjamanService.instance,
       _pengingatService = pengingatService ?? PengingatService.instance,
       _auditService = auditService ?? AuditService.instance,
       _backupLaporanService =
           backupLaporanService ?? BackupLaporanService.instance;

  final PeminjamanService _peminjamanService;
  final PengingatService _pengingatService;
  final AuditService _auditService;
  final BackupLaporanService _backupLaporanService;

  // Mengambil semua data peminjaman dari storage lokal.
  Future<List<PeminjamanItem>> loadItems() async {
    return _peminjamanService.getAll();
  }

  // Menambahkan item baru ke storage dan mengatur reminder terkait.
  Future<PeminjamanItem> tambahItem(PeminjamanItem item) async {
    final saved = await _peminjamanService.add(item);
    await _pengingatService.jadwalkanPengingatUntukItem(saved);
    await _auditService.tambahLog(
      action: 'TAMBAH',
      description: 'Tambah pinjam: ${saved.nama} - ${saved.barang}',
    );
    return saved;
  }

  // Memperbarui item yang ada dan menyinkronkan reminder berdasarkan status terbaru.
  Future<PeminjamanItem> editItem(PeminjamanItem item) async {
    await _peminjamanService.update(item);
    if (item.sudahDikembalikan) {
      await _pengingatService.batalkanPengingatUntukItem(item);
    } else {
      await _pengingatService.jadwalkanPengingatUntukItem(item);
    }
    await _auditService.tambahLog(
      action: 'EDIT',
      description: 'Edit pinjam: ${item.nama} - ${item.barang}',
    );
    return item;
  }

  // Menandai item sebagai dikembalikan dan membatalkan seluruh reminder.
  Future<PeminjamanItem> tandaiDikembalikan(PeminjamanItem item) async {
    final updated = item.copyWith(status: 'Dikembalikan');
    await _peminjamanService.update(updated);
    await _pengingatService.batalkanPengingatUntukItem(updated);
    await _auditService.tambahLog(
      action: 'DIKEMBALIKAN',
      description: 'Selesai: ${updated.nama} - ${updated.barang}',
    );
    return updated;
  }

  // Menghapus item dari storage dan memastikan reminder ikut dibatalkan.
  Future<void> hapusItem(PeminjamanItem item) async {
    await _pengingatService.batalkanPengingatUntukItem(item);
    await _peminjamanService.delete(item);
    await _auditService.tambahLog(
      action: 'HAPUS',
      description: 'Hapus pinjam: ${item.nama} - ${item.barang}',
    );
  }

  // Mengekspor backup JSON dari data saat ini.
  Future<String> backupJson(List<PeminjamanItem> items) async {
    final path = await _backupLaporanService.exportBackupJson(items);
    await _auditService.tambahLog(
      action: 'BACKUP',
      description: 'Backup JSON: $path',
    );
    return path;
  }

  // Melakukan restore data dari path file JSON lalu menyinkronkan reminder.
  Future<List<PeminjamanItem>> restoreFromJsonPath(String path) async {
    final imported = await _backupLaporanService.importBackupJson(path);
    final saved = await _peminjamanService.replaceAll(imported);
    await _pengingatService.sinkronkanSemuaPengingat(saved);
    await _auditService.tambahLog(
      action: 'RESTORE',
      description: 'Restore JSON dari: $path (total ${saved.length} item)',
    );
    return saved;
  }

  // Mengekspor laporan CSV bulan berjalan.
  Future<String> exportCsvBulanIni(List<PeminjamanItem> items) async {
    final now = DateTime.now();
    final path = await _backupLaporanService.exportCsvBulanan(
      items: items,
      month: now.month,
      year: now.year,
    );
    await _auditService.tambahLog(
      action: 'EXPORT CSV',
      description: 'Export CSV bulan ini: $path',
    );
    return path;
  }

  // Mengekspor laporan PDF bulan berjalan.
  Future<String> exportPdfBulanIni(List<PeminjamanItem> items) async {
    final now = DateTime.now();
    final path = await _backupLaporanService.exportPdfBulanan(
      items: items,
      month: now.month,
      year: now.year,
    );
    await _auditService.tambahLog(
      action: 'EXPORT PDF',
      description: 'Export PDF bulan ini: $path',
    );
    return path;
  }

  // Mengambil log audit terbaru untuk ditampilkan di dialog.
  List<AuditEntry> getAuditTrail() {
    return _auditService.getAll();
  }

  // Menyimpan log error umum agar jejak kegagalan tetap terdokumentasi.
  Future<void> logError({required String action, required Object error}) async {
    await _auditService.tambahLog(
      action: action,
      description: error.toString(),
    );
  }

  // Mengirim reminder WA massal berdasarkan kriteria H-1/H/terlambat.
  Future<int> kirimWaMassal({
    required List<PeminjamanItem> items,
    required HomeController controller,
  }) async {
    final targets = items
        .where((item) => _perluReminderWaMassal(item, controller))
        .toList();
    if (targets.isEmpty) return 0;

    // Mengurutkan target berdasarkan jatuh tempo agar prioritas mendesak diproses dulu.
    targets.sort((a, b) {
      final aDate =
          controller.parseTanggalLokal(a.tanggalPengembalian) ?? DateTime(9999);
      final bDate =
          controller.parseTanggalLokal(b.tanggalPengembalian) ?? DateTime(9999);
      return aDate.compareTo(bDate);
    });

    var berhasil = 0;
    // Membuka URL WA satu per satu agar tidak bentrok di launcher sistem.
    for (final item in targets) {
      try {
        final nomor = _normalisasiNomorWa(item.nomorWa);
        final pesan = Uri.encodeComponent(
          'Halo ${item.nama}, pengingat peminjaman "${item.barang}". '
          'Jadwal pengembalian: ${item.tanggalPengembalian}.',
        );
        final uri = Uri.parse('https://wa.me/$nomor?text=$pesan');
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (opened) berhasil++;
      } catch (_) {
        // Tetap lanjut agar target lain tidak terhenti akibat satu nomor bermasalah.
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }

    await _auditService.tambahLog(
      action: 'WA MASSAL',
      description: 'WA massal: $berhasil/${targets.length} berhasil dibuka.',
    );
    return berhasil;
  }

  // Mengecek apakah item layak masuk kandidat reminder WA massal.
  bool _perluReminderWaMassal(PeminjamanItem item, HomeController controller) {
    if (item.sudahDikembalikan) return false;
    if (item.nomorWa.trim().isEmpty) return false;
    if (!item.punyaTanggalPengembalian) return false;
    final jatuhTempo = controller.parseTanggalLokal(item.tanggalPengembalian);
    if (jatuhTempo == null) return false;
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final tempo = DateTime(jatuhTempo.year, jatuhTempo.month, jatuhTempo.day);
    final selisih = tempo.difference(hariIni).inDays;
    return selisih <= 1;
  }

  // Menstandarkan nomor WA agar kompatibel dengan URL wa.me.
  String _normalisasiNomorWa(String nomor) {
    var hasil = nomor.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (hasil.startsWith('+')) {
      hasil = hasil.substring(1);
    }
    if (hasil.startsWith('0')) {
      hasil = '62${hasil.substring(1)}';
    }
    return hasil;
  }
}
