import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:portaldata/display/crudpinjam.dart';
import 'package:portaldata/display/peminjaman.dart';
import 'package:portaldata/display/status_peminjaman_dialog.dart';
import 'package:portaldata/servis/audit_service.dart';
import 'package:portaldata/servis/backup_laporan_service.dart';
import 'package:portaldata/servis/pengingat_service.dart';
import 'package:portaldata/servis/peminjaman_service.dart';
import 'package:portaldata/splash.dart';
import 'package:url_launcher/url_launcher.dart';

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

class MainApp extends StatelessWidget {
  const MainApp({super.key});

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

enum _StatusFilter { semua, dipinjam, dikembalikan, terlambat }

enum _SortFilter { terbaru, jatuhTempoTerdekat, jatuhTempoTerjauh, namaAZ }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Menyimpan key scaffold agar drawer/offcanvas bisa dibuka dari tombol header.
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  // Menyimpan daftar item peminjaman yang akan ditampilkan.
  final List<PeminjamanItem> _items = [];
  // Menyimpan query pencarian agar daftar bisa difilter realtime.
  final TextEditingController _searchController = TextEditingController();
  // Menandai status loading saat data awal sedang dibaca.
  bool _isLoading = true;
  // Menyimpan filter status aktif untuk daftar peminjaman.
  _StatusFilter _statusFilter = _StatusFilter.semua;
  // Menyimpan mode urut data agar pengguna bisa memilih prioritas tampilan.
  _SortFilter _sortFilter = _SortFilter.terbaru;

  // Memetakan singkatan bulan Indonesia/umum ke angka bulan untuk parsing tanggal teks.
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

  // Memuat data saat halaman pertama kali dibuat.
  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  // Melepas controller pencarian agar tidak menimbulkan memory leak.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Menampilkan snackbar informasi sederhana untuk feedback ke pengguna.
  void _showInfo(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Menampilkan snackbar error agar masalah tidak muncul sebagai crash.
  void _showError(String message) {
    // Menampilkan prefix Error agar pengguna paham bahwa aksi gagal.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Error: $message')));
  }

  // Mengambil semua data peminjaman dari penyimpanan lokal.
  Future<void> _loadItems() async {
    try {
      final savedItems = PeminjamanService.instance.getAll();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(savedItems);
      });
    } catch (e) {
      // Menampilkan notifikasi error saat baca data gagal.
      if (mounted) _showError('Gagal memuat data peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR LOAD',
        description: e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Membuka form tambah peminjaman, lalu menyimpan hasil input ke daftar.
  Future<void> _tambahPinjam() async {
    try {
      final result = await showTambahPinjamDialog(context);
      if (result == null) return;

      final saved = await PeminjamanService.instance.add(result);
      // Menjadwalkan pengingat H-1/H setelah item baru berhasil disimpan.
      await PengingatService.instance.jadwalkanPengingatUntukItem(saved);
      await AuditService.instance.tambahLog(
        action: 'TAMBAH',
        description: 'Tambah pinjam: ${saved.nama} - ${saved.barang}',
      );
      if (!mounted) return;

      setState(() {
        _items.insert(0, saved);
      });
    } catch (e) {
      // Menampilkan notifikasi error saat proses tambah gagal.
      if (mounted) _showError('Gagal menambah data peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR TAMBAH',
        description: e.toString(),
      );
    }
  }

  // Membuka form edit dan memperbarui item yang dipilih.
  Future<void> _onEditItem(PeminjamanItem item) async {
    try {
      final result = await showEditPinjamDialog(context, item);
      if (result == null) return;

      await PeminjamanService.instance.update(result);
      // Menyesuaikan jadwal reminder setelah data item diperbarui.
      if (result.sudahDikembalikan) {
        await PengingatService.instance.batalkanPengingatUntukItem(result);
      } else {
        await PengingatService.instance.jadwalkanPengingatUntukItem(result);
      }
      await AuditService.instance.tambahLog(
        action: 'EDIT',
        description: 'Edit pinjam: ${result.nama} - ${result.barang}',
      );
      if (!mounted) return;

      final index = _items.indexWhere((e) => e.hiveKey == item.hiveKey);
      if (index == -1) return;
      setState(() {
        _items[index] = result;
      });
    } catch (e) {
      // Menampilkan notifikasi error saat proses edit gagal.
      if (mounted) _showError('Gagal memperbarui data peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR EDIT',
        description: e.toString(),
      );
    }
  }

  // Membuka dialog status, lalu memperbarui status item jika disetujui.
  Future<void> _onTapItem(PeminjamanItem item) async {
    try {
      final shouldUpdate = await showStatusPeminjamanDialog(context, item);
      if (shouldUpdate != true) return;

      final updated = item.copyWith(status: 'Dikembalikan');
      await PeminjamanService.instance.update(updated);
      // Membatalkan pengingat karena item sudah dikembalikan.
      await PengingatService.instance.batalkanPengingatUntukItem(updated);
      await AuditService.instance.tambahLog(
        action: 'DIKEMBALIKAN',
        description: 'Selesai: ${updated.nama} - ${updated.barang}',
      );
      if (!mounted) return;

      final index = _items.indexWhere((e) => e.hiveKey == item.hiveKey);
      if (index == -1) return;
      setState(() {
        _items[index] = updated;
      });
    } catch (e) {
      // Menampilkan notifikasi error saat update status gagal.
      if (mounted) _showError('Gagal memperbarui status peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR STATUS',
        description: e.toString(),
      );
    }
  }

  // Menampilkan konfirmasi hapus lalu menghapus item dari storage dan UI.
  Future<void> _onDeleteItem(PeminjamanItem item) async {
    try {
      final shouldDelete = await showHapusPinjamDialog(context, item);
      if (!shouldDelete) return;

      // Membatalkan pengingat terlebih dahulu agar notifikasi item terhapus tidak muncul lagi.
      await PengingatService.instance.batalkanPengingatUntukItem(item);
      await PeminjamanService.instance.delete(item);
      await AuditService.instance.tambahLog(
        action: 'HAPUS',
        description: 'Hapus pinjam: ${item.nama} - ${item.barang}',
      );
      if (!mounted) return;

      setState(() {
        _items.removeWhere((e) => e.hiveKey == item.hiveKey);
      });
    } catch (e) {
      // Menampilkan notifikasi error saat proses hapus gagal.
      if (mounted) _showError('Gagal menghapus data peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR HAPUS',
        description: e.toString(),
      );
    }
  }

  // Mengubah teks tanggal format `dd MMM yyyy` menjadi DateTime.
  DateTime? _parseTanggalLokal(String value) {
    final bagian = value.trim().split(RegExp(r'\s+'));
    if (bagian.length != 3) {
      return null;
    }

    final hari = int.tryParse(bagian[0]);
    final bulan = _monthMap[bagian[1].toLowerCase()];
    final tahun = int.tryParse(bagian[2]);
    if (hari == null || bulan == null || tahun == null) {
      return null;
    }

    return DateTime(tahun, bulan, hari);
  }

  // Mengecek apakah item sudah lewat tanggal pengembalian dan belum dikembalikan.
  bool _isTerlambat(PeminjamanItem item) {
    if (item.sudahDikembalikan || !item.punyaTanggalPengembalian) return false;
    final jatuhTempo = _parseTanggalLokal(item.tanggalPengembalian);
    if (jatuhTempo == null) return false;
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final tanggalTempo = DateTime(
      jatuhTempo.year,
      jatuhTempo.month,
      jatuhTempo.day,
    );
    return tanggalTempo.isBefore(hariIni);
  }

  // Menghasilkan daftar item yang sudah diproses pencarian, filter status, dan sorting.
  List<PeminjamanItem> _buildFilteredSortedItems() {
    final query = _searchController.text.trim().toLowerCase();

    // Menyaring item berdasar query teks pengguna.
    final filtered = _items.where((item) {
      if (query.isEmpty) return true;
      final gabungan =
          '${item.nama} ${item.barang} ${item.tanggal} ${item.tanggalPengembalian}'
              .toLowerCase();
      return gabungan.contains(query);
    }).toList();

    // Menyaring item berdasar status chip yang dipilih pengguna.
    final byStatus = filtered.where((item) {
      switch (_statusFilter) {
        case _StatusFilter.semua:
          return true;
        case _StatusFilter.dipinjam:
          return !item.sudahDikembalikan;
        case _StatusFilter.dikembalikan:
          return item.sudahDikembalikan;
        case _StatusFilter.terlambat:
          return _isTerlambat(item);
      }
    }).toList();

    // Mengurutkan data sesuai pilihan user agar daftar lebih mudah diprioritaskan.
    switch (_sortFilter) {
      case _SortFilter.terbaru:
        return byStatus;
      case _SortFilter.namaAZ:
        byStatus.sort(
          (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
        );
        return byStatus;
      case _SortFilter.jatuhTempoTerdekat:
        byStatus.sort((a, b) {
          final aDate = _parseTanggalLokal(a.tanggalPengembalian);
          final bDate = _parseTanggalLokal(b.tanggalPengembalian);
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return aDate.compareTo(bDate);
        });
        return byStatus;
      case _SortFilter.jatuhTempoTerjauh:
        byStatus.sort((a, b) {
          final aDate = _parseTanggalLokal(a.tanggalPengembalian);
          final bDate = _parseTanggalLokal(b.tanggalPengembalian);
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        });
        return byStatus;
    }
  }

  // Menstandarkan nomor WA agar kompatibel dengan URL `wa.me`.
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

  // Mengecek apakah item perlu masuk kandidat reminder WA massal.
  bool _perluReminderWaMassal(PeminjamanItem item) {
    if (item.sudahDikembalikan) return false;
    if (item.nomorWa.trim().isEmpty) return false;
    if (!item.punyaTanggalPengembalian) return false;
    final jatuhTempo = _parseTanggalLokal(item.tanggalPengembalian);
    if (jatuhTempo == null) return false;
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final tempo = DateTime(jatuhTempo.year, jatuhTempo.month, jatuhTempo.day);
    final selisih = tempo.difference(hariIni).inDays;
    return selisih <= 1;
  }

  // Mengirim reminder WA massal untuk item H-1, H, dan terlambat.
  Future<void> _kirimReminderWaMassal() async {
    final targets = _items.where(_perluReminderWaMassal).toList();
    if (targets.isEmpty) {
      _showInfo('Tidak ada kandidat reminder WA saat ini.');
      return;
    }

    // Mengurutkan target berdasarkan jatuh tempo agar prioritas mendesak dikirim dulu.
    targets.sort((a, b) {
      final aDate = _parseTanggalLokal(a.tanggalPengembalian) ?? DateTime(9999);
      final bDate = _parseTanggalLokal(b.tanggalPengembalian) ?? DateTime(9999);
      return aDate.compareTo(bDate);
    });

    var berhasil = 0;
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
        if (opened) {
          berhasil++;
        }
      } catch (_) {
        // Melanjutkan iterasi agar item lain tetap diproses walaupun satu gagal.
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }

    if (!mounted) return;
    _showInfo(
      'Reminder WA dibuka untuk $berhasil dari ${targets.length} peminjam.',
    );
    await AuditService.instance.tambahLog(
      action: 'WA MASSAL',
      description: 'WA massal: $berhasil/${targets.length} berhasil dibuka.',
    );
  }

  // Mengekspor backup JSON dari seluruh data peminjaman saat ini.
  Future<void> _backupData() async {
    try {
      final path = await BackupLaporanService.instance.exportBackupJson(_items);
      _showInfo('Backup tersimpan di: $path');
      await AuditService.instance.tambahLog(
        action: 'BACKUP',
        description: 'Backup JSON: $path',
      );
    } catch (e) {
      // Menampilkan notifikasi error jika proses backup gagal.
      _showError('Gagal membuat backup data.');
      await AuditService.instance.tambahLog(
        action: 'ERROR BACKUP',
        description: e.toString(),
      );
    }
  }

  // Memulihkan data dari file backup JSON yang dipilih pengguna.
  Future<void> _restoreData() async {
    try {
      final file = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null || file.files.isEmpty) return;
      final path = file.files.single.path;
      if (path == null || path.isEmpty) return;

      final imported = await BackupLaporanService.instance.importBackupJson(
        path,
      );
      final saved = await PeminjamanService.instance.replaceAll(imported);
      await PengingatService.instance.sinkronkanSemuaPengingat(saved);
      await AuditService.instance.tambahLog(
        action: 'RESTORE',
        description: 'Restore JSON dari: $path (total ${saved.length} item)',
      );
      if (!mounted) return;

      setState(() {
        _items
          ..clear()
          ..addAll(saved.reversed);
      });
      _showInfo('Restore berhasil: ${saved.length} data dimuat.');
    } catch (e) {
      // Menampilkan notifikasi error jika restore gagal.
      if (mounted) _showError('Gagal restore data backup.');
      await AuditService.instance.tambahLog(
        action: 'ERROR RESTORE',
        description: e.toString(),
      );
    }
  }

  // Mengekspor laporan CSV untuk bulan berjalan berdasarkan tanggal pinjam.
  Future<void> _exportCsvBulanIni() async {
    try {
      final now = DateTime.now();
      final path = await BackupLaporanService.instance.exportCsvBulanan(
        items: _items,
        month: now.month,
        year: now.year,
      );
      _showInfo('Laporan CSV tersimpan di: $path');
      await AuditService.instance.tambahLog(
        action: 'EXPORT CSV',
        description: 'Export CSV bulan ini: $path',
      );
    } catch (e) {
      // Menampilkan notifikasi error jika export CSV gagal.
      _showError('Gagal export laporan CSV.');
      await AuditService.instance.tambahLog(
        action: 'ERROR CSV',
        description: e.toString(),
      );
    }
  }

  // Mengekspor laporan PDF untuk bulan berjalan berdasarkan tanggal pinjam.
  Future<void> _exportPdfBulanIni() async {
    try {
      final now = DateTime.now();
      final path = await BackupLaporanService.instance.exportPdfBulanan(
        items: _items,
        month: now.month,
        year: now.year,
      );
      _showInfo('Laporan PDF tersimpan di: $path');
      await AuditService.instance.tambahLog(
        action: 'EXPORT PDF',
        description: 'Export PDF bulan ini: $path',
      );
    } catch (e) {
      // Menampilkan notifikasi error jika export PDF gagal.
      _showError('Gagal export laporan PDF.');
      await AuditService.instance.tambahLog(
        action: 'ERROR PDF',
        description: e.toString(),
      );
    }
  }

  // Menampilkan dialog sederhana berisi daftar log audit terbaru.
  Future<void> _lihatAuditTrail() async {
    final logs = AuditService.instance.getAll();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Audit Trail'),
          content: SizedBox(
            width: double.maxFinite,
            child: logs.isEmpty
                ? const Text('Belum ada log aktivitas.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: logs.length,
                    separatorBuilder: (_, index) => const Divider(height: 12),
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.action,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.timestampIso,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // Menjalankan aksi menu data sesuai item yang dipilih user.
  Future<void> _onDataMenuSelected(String value) async {
    switch (value) {
      case 'backup':
        await _backupData();
        break;
      case 'restore':
        await _restoreData();
        break;
      case 'csv':
        await _exportCsvBulanIni();
        break;
      case 'pdf':
        await _exportPdfBulanIni();
        break;
      case 'audit':
        await _lihatAuditTrail();
        break;
    }
  }

  // Membuka offcanvas dari sisi kiri saat tombol menu ditekan.
  void _openOffcanvas() {
    // Mengakses state scaffold untuk memicu animasi drawer.
    _scaffoldKey.currentState?.openDrawer();
  }

  // Membangun konten offcanvas berisi pintasan fitur data dan aksi cepat.
  Widget _buildOffcanvasMenu() {
    return Drawer(
      width: 300,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Menu Cepat',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Akses fitur penting dari panel samping.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text('WA Massal'),
              onTap: () async {
                Navigator.pop(context);
                await _kirimReminderWaMassal();
              },
            ),
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: const Text('Backup JSON'),
              onTap: () async {
                Navigator.pop(context);
                await _backupData();
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore_page_outlined),
              title: const Text('Restore JSON'),
              onTap: () async {
                Navigator.pop(context);
                await _restoreData();
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Export CSV Bulan Ini'),
              onTap: () async {
                Navigator.pop(context);
                await _exportCsvBulanIni();
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Export PDF Bulan Ini'),
              onTap: () async {
                Navigator.pop(context);
                await _exportPdfBulanIni();
              },
            ),
            ListTile(
              leading: const Icon(Icons.history_edu_outlined),
              title: const Text('Lihat Audit Trail'),
              onTap: () async {
                Navigator.pop(context);
                await _lihatAuditTrail();
              },
            ),
          ],
        ),
      ),
    );
  }

  // Mengembalikan label status untuk ditampilkan pada ChoiceChip.
  String _labelStatusFilter(_StatusFilter value) {
    switch (value) {
      case _StatusFilter.semua:
        return 'Semua';
      case _StatusFilter.dipinjam:
        return 'Dipinjam';
      case _StatusFilter.dikembalikan:
        return 'Dikembalikan';
      case _StatusFilter.terlambat:
        return 'Terlambat';
    }
  }

  // Mengembalikan label sort untuk ditampilkan di tombol popup.
  String _labelSortFilter(_SortFilter value) {
    switch (value) {
      case _SortFilter.terbaru:
        return 'Terbaru';
      case _SortFilter.jatuhTempoTerdekat:
        return 'Tempo terdekat';
      case _SortFilter.jatuhTempoTerjauh:
        return 'Tempo terjauh';
      case _SortFilter.namaAZ:
        return 'Nama A-Z';
    }
  }

  // Membangun tampilan utama halaman dashboard peminjaman.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filteredItems = _buildFilteredSortedItems();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF3F5F9),
      drawer: _buildOffcanvasMenu(),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
              child: Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: IconButton(
                      onPressed: _openOffcanvas,
                      icon: const Icon(
                        Icons.menu_rounded,
                        size: 28,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Dashboard',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Arial',
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCFCFD),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(36),
                  ),
                  border: Border.all(color: const Color(0xFFE8ECF2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                          child: Row(
                            children: [
                              const Text(
                                'Peminjam',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${filteredItems.length}/${_items.length}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              PopupMenuButton<String>(
                                onSelected: _onDataMenuSelected,
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'backup',
                                    child: Text('Backup JSON'),
                                  ),
                                  PopupMenuItem(
                                    value: 'restore',
                                    child: Text('Restore JSON'),
                                  ),
                                  PopupMenuItem(
                                    value: 'csv',
                                    child: Text('Export CSV Bulan Ini'),
                                  ),
                                  PopupMenuItem(
                                    value: 'pdf',
                                    child: Text('Export PDF Bulan Ini'),
                                  ),
                                  PopupMenuItem(
                                    value: 'audit',
                                    child: Text('Lihat Audit Trail'),
                                  ),
                                ],
                                child: Chip(
                                  avatar: const Icon(
                                    Icons.storage_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Data'),
                                  backgroundColor: const Color(0xFFF1F5F9),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: _kirimReminderWaMassal,
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  backgroundColor: const Color(0xFF0F766E),
                                ),
                                icon: const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 16,
                                ),
                                label: const Text('WA Massal'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: TextField(
                            controller: _searchController,
                            // Memperbarui daftar saat query berubah agar hasil langsung terlihat.
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Cari nama/barang/tanggal...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final value in _StatusFilter.values)
                                ChoiceChip(
                                  label: Text(_labelStatusFilter(value)),
                                  selected: _statusFilter == value,
                                  onSelected: (_) {
                                    setState(() {
                                      _statusFilter = value;
                                    });
                                  },
                                ),
                              PopupMenuButton<_SortFilter>(
                                onSelected: (value) {
                                  setState(() {
                                    _sortFilter = value;
                                  });
                                },
                                itemBuilder: (context) {
                                  return _SortFilter.values
                                      .map(
                                        (value) => PopupMenuItem<_SortFilter>(
                                          value: value,
                                          child: Text(_labelSortFilter(value)),
                                        ),
                                      )
                                      .toList();
                                },
                                child: Chip(
                                  avatar: const Icon(
                                    Icons.sort_rounded,
                                    size: 18,
                                  ),
                                  label: Text(_labelSortFilter(_sortFilter)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          height: 1,
                          color: const Color(0xFFE6EAF0),
                        ),
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : PeminjamanList(
                                  items: filteredItems,
                                  onTapItem: _onTapItem,
                                  onDeleteItem: _onDeleteItem,
                                  onEditItem: _onEditItem,
                                ),
                        ),
                      ],
                    ),
                    Positioned(
                      right: 18,
                      bottom: 18,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0EA5A4), Color(0xFF0F766E)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF0F766E,
                              ).withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: _tambahPinjam,
                            child: const SizedBox(
                              width: 56,
                              height: 56,
                              child: Icon(
                                Icons.add_rounded,
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
