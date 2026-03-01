import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:portaldata/display/crudpinjam.dart';
import 'package:portaldata/display/home/home_controller.dart';
import 'package:portaldata/display/offcanvas_menu.dart';
import 'package:portaldata/display/peminjaman.dart';
import 'package:portaldata/display/status_peminjaman_dialog.dart';
import 'package:portaldata/servis/audit_service.dart';
import 'package:portaldata/servis/backup_laporan_service.dart';
import 'package:portaldata/servis/pengingat_service.dart';
import 'package:portaldata/servis/peminjaman_service.dart';
import 'package:url_launcher/url_launcher.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Menyimpan key scaffold agar drawer/offcanvas bisa dibuka dari tombol header.
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  // Menyimpan state + logic filter/sort/list agar halaman lebih modular.
  final HomeController _controller = HomeController();
  // Menyimpan query pencarian agar daftar bisa difilter realtime.
  final TextEditingController _searchController = TextEditingController();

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
    _controller.dispose();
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
      _controller.setItems(savedItems);
    } catch (e) {
      // Menampilkan notifikasi error saat baca data gagal.
      if (mounted) _showError('Gagal memuat data peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR LOAD',
        description: e.toString(),
      );
    } finally {
      if (mounted) _controller.setLoading(false);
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
      _controller.insertItem(saved);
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
      _controller.updateItemByHiveKey(item.hiveKey, result);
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
      _controller.updateItemByHiveKey(item.hiveKey, updated);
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
      _controller.removeItemByHiveKey(item.hiveKey);
    } catch (e) {
      // Menampilkan notifikasi error saat proses hapus gagal.
      if (mounted) _showError('Gagal menghapus data peminjaman.');
      await AuditService.instance.tambahLog(
        action: 'ERROR HAPUS',
        description: e.toString(),
      );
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
    final jatuhTempo = _controller.parseTanggalLokal(item.tanggalPengembalian);
    if (jatuhTempo == null) return false;
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final tempo = DateTime(jatuhTempo.year, jatuhTempo.month, jatuhTempo.day);
    final selisih = tempo.difference(hariIni).inDays;
    return selisih <= 1;
  }

  // Mengirim reminder WA massal untuk item H-1, H, dan terlambat.
  Future<void> _kirimReminderWaMassal() async {
    final targets = _controller.items.where(_perluReminderWaMassal).toList();
    if (targets.isEmpty) {
      _showInfo('Tidak ada kandidat reminder WA saat ini.');
      return;
    }

    // Mengurutkan target berdasarkan jatuh tempo agar prioritas mendesak dikirim dulu.
    targets.sort((a, b) {
      final aDate =
          _controller.parseTanggalLokal(a.tanggalPengembalian) ??
          DateTime(9999);
      final bDate =
          _controller.parseTanggalLokal(b.tanggalPengembalian) ??
          DateTime(9999);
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
      final path = await BackupLaporanService.instance.exportBackupJson(
        _controller.items,
      );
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
      _controller.setItems(saved);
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
        items: _controller.items,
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
        items: _controller.items,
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

  // Membuka offcanvas dari sisi kiri saat tombol menu ditekan.
  void _openOffcanvas() {
    // Mengakses state scaffold untuk memicu animasi drawer.
    _scaffoldKey.currentState?.openDrawer();
  }

  // Membangun tampilan utama halaman dashboard peminjaman.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final filteredItems = _controller.filteredItems;
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFF3F5F9),
          drawer: OffcanvasMenu(
            onWaMassal: _kirimReminderWaMassal,
            onBackupJson: _backupData,
            onRestoreJson: _restoreData,
            onExportCsv: _exportCsvBulanIni,
            onExportPdf: _exportPdfBulanIni,
            onAuditTrail: _lihatAuditTrail,
          ),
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
                                      '${filteredItems.length}/${_controller.items.length}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: TextField(
                                controller: _searchController,
                                // Memperbarui daftar saat query berubah agar hasil langsung terlihat.
                                onChanged: _controller.setSearchQuery,
                                decoration: InputDecoration(
                                  hintText: 'Cari nama/barang/tanggal...',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon: _searchController.text.isEmpty
                                      ? null
                                      : IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            _controller.setSearchQuery('');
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  for (final value in StatusFilter.values)
                                    ChoiceChip(
                                      label: Text(
                                        _controller.labelStatusFilter(value),
                                      ),
                                      selected:
                                          _controller.statusFilter == value,
                                      onSelected: (_) {
                                        _controller.setStatusFilter(value);
                                      },
                                    ),
                                  PopupMenuButton<SortFilter>(
                                    onSelected: (value) {
                                      _controller.setSortFilter(value);
                                    },
                                    itemBuilder: (context) {
                                      return SortFilter.values
                                          .map(
                                            (value) =>
                                                PopupMenuItem<SortFilter>(
                                                  value: value,
                                                  child: Text(
                                                    _controller.labelSortFilter(
                                                      value,
                                                    ),
                                                  ),
                                                ),
                                          )
                                          .toList();
                                    },
                                    child: Chip(
                                      avatar: const Icon(
                                        Icons.sort_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        _controller.labelSortFilter(
                                          _controller.sortFilter,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              height: 1,
                              color: const Color(0xFFE6EAF0),
                            ),
                            Expanded(
                              child: _controller.isLoading
                                  ? const Center(
                                      child: CircularProgressIndicator(),
                                    )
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
      },
    );
  }
}
