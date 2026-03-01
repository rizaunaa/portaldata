import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:portaldata/display/crudpinjam.dart';
import 'package:portaldata/display/home/home_actions_service.dart';
import 'package:portaldata/display/home/home_controller.dart';
import 'package:portaldata/display/home/widgets/home_control_panel.dart';
import 'package:portaldata/display/home/widgets/home_top_bar.dart';
import 'package:portaldata/display/offcanvas_menu.dart';
import 'package:portaldata/display/peminjaman.dart';
import 'package:portaldata/display/status_peminjaman_dialog.dart';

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
  // Menyimpan service aksi agar use-case halaman terpusat dan mudah dirawat.
  final HomeActionsService _actions = HomeActionsService();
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
      final savedItems = await _actions.loadItems();
      _controller.setItems(savedItems);
    } catch (e) {
      // Menampilkan notifikasi error saat baca data gagal.
      if (mounted) _showError('Gagal memuat data peminjaman.');
      await _actions.logError(action: 'ERROR LOAD', error: e);
    } finally {
      if (mounted) _controller.setLoading(false);
    }
  }

  // Membuka form tambah peminjaman, lalu menyimpan hasil input ke daftar.
  Future<void> _tambahPinjam() async {
    try {
      final result = await showTambahPinjamDialog(context);
      if (result == null) return;
      // Menyimpan item baru via service aksi agar alur tambah terpusat.
      final saved = await _actions.tambahItem(result);
      if (!mounted) return;
      _controller.insertItem(saved);
    } catch (e) {
      // Menampilkan notifikasi error saat proses tambah gagal.
      if (mounted) _showError('Gagal menambah data peminjaman.');
      await _actions.logError(action: 'ERROR TAMBAH', error: e);
    }
  }

  // Membuka form edit dan memperbarui item yang dipilih.
  Future<void> _onEditItem(PeminjamanItem item) async {
    try {
      final result = await showEditPinjamDialog(context, item);
      if (result == null) return;
      // Mengirim hasil edit ke service agar sinkronisasi reminder ikut dijalankan.
      await _actions.editItem(result);
      if (!mounted) return;
      _controller.updateItemByHiveKey(item.hiveKey, result);
    } catch (e) {
      // Menampilkan notifikasi error saat proses edit gagal.
      if (mounted) _showError('Gagal memperbarui data peminjaman.');
      await _actions.logError(action: 'ERROR EDIT', error: e);
    }
  }

  // Membuka dialog status, lalu memperbarui status item jika disetujui.
  Future<void> _onTapItem(PeminjamanItem item) async {
    try {
      final shouldUpdate = await showStatusPeminjamanDialog(context, item);
      if (shouldUpdate != true) return;
      // Menandai item selesai melalui service agar persistence + reminder tetap konsisten.
      final updated = await _actions.tandaiDikembalikan(item);
      if (!mounted) return;
      _controller.updateItemByHiveKey(item.hiveKey, updated);
    } catch (e) {
      // Menampilkan notifikasi error saat update status gagal.
      if (mounted) _showError('Gagal memperbarui status peminjaman.');
      await _actions.logError(action: 'ERROR STATUS', error: e);
    }
  }

  // Menampilkan konfirmasi hapus lalu menghapus item dari storage dan UI.
  Future<void> _onDeleteItem(PeminjamanItem item) async {
    try {
      final shouldDelete = await showHapusPinjamDialog(context, item);
      if (!shouldDelete) return;
      // Menghapus item melalui service agar pengingat ikut dibersihkan.
      await _actions.hapusItem(item);
      if (!mounted) return;
      _controller.removeItemByHiveKey(item.hiveKey);
    } catch (e) {
      // Menampilkan notifikasi error saat proses hapus gagal.
      if (mounted) _showError('Gagal menghapus data peminjaman.');
      await _actions.logError(action: 'ERROR HAPUS', error: e);
    }
  }

  // Mengirim reminder WA massal untuk item H-1, H, dan terlambat.
  Future<void> _kirimReminderWaMassal() async {
    try {
      // Mendelegasikan proses WA massal ke service agar logika bisnis tidak menumpuk di UI.
      final berhasil = await _actions.kirimWaMassal(
        items: _controller.items,
        controller: _controller,
      );
      if (!mounted) return;
      if (berhasil == 0) {
        _showInfo('Tidak ada kandidat reminder WA saat ini.');
      } else {
        _showInfo('Reminder WA dibuka untuk $berhasil peminjam.');
      }
    } catch (e) {
      // Menampilkan notifikasi error jika proses WA massal gagal total.
      if (mounted) _showError('Gagal menjalankan reminder WA massal.');
      await _actions.logError(action: 'ERROR WA MASSAL', error: e);
    }
  }

  // Mengekspor backup JSON dari seluruh data peminjaman saat ini.
  Future<void> _backupData() async {
    try {
      // Meminta service membuat file backup JSON agar detail IO terisolasi dari layer UI.
      final path = await _actions.backupJson(_controller.items);
      _showInfo('Backup tersimpan di: $path');
    } catch (e) {
      // Menampilkan notifikasi error jika proses backup gagal.
      _showError('Gagal membuat backup data.');
      await _actions.logError(action: 'ERROR BACKUP', error: e);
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
      // Menjalankan restore via service agar data + reminder tersinkron dalam satu alur.
      final saved = await _actions.restoreFromJsonPath(path);
      if (!mounted) return;
      _controller.setItems(saved);
      _showInfo('Restore berhasil: ${saved.length} data dimuat.');
    } catch (e) {
      // Menampilkan notifikasi error jika restore gagal.
      if (mounted) _showError('Gagal restore data backup.');
      await _actions.logError(action: 'ERROR RESTORE', error: e);
    }
  }

  // Mengekspor laporan CSV untuk bulan berjalan berdasarkan tanggal pinjam.
  Future<void> _exportCsvBulanIni() async {
    try {
      // Memicu export CSV bulan ini lewat service agar aturan laporan terpusat.
      final path = await _actions.exportCsvBulanIni(_controller.items);
      _showInfo('Laporan CSV tersimpan di: $path');
    } catch (e) {
      // Menampilkan notifikasi error jika export CSV gagal.
      _showError('Gagal export laporan CSV.');
      await _actions.logError(action: 'ERROR CSV', error: e);
    }
  }

  // Mengekspor laporan PDF untuk bulan berjalan berdasarkan tanggal pinjam.
  Future<void> _exportPdfBulanIni() async {
    try {
      // Memicu export PDF bulan ini lewat service agar aturan laporan terpusat.
      final path = await _actions.exportPdfBulanIni(_controller.items);
      _showInfo('Laporan PDF tersimpan di: $path');
    } catch (e) {
      // Menampilkan notifikasi error jika export PDF gagal.
      _showError('Gagal export laporan PDF.');
      await _actions.logError(action: 'ERROR PDF', error: e);
    }
  }

  // Menampilkan dialog sederhana berisi daftar log audit terbaru.
  Future<void> _lihatAuditTrail() async {
    // Mengambil data audit dari service agar sumber data konsisten.
    final logs = _actions.getAuditTrail();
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
                HomeTopBar(onOpenMenu: _openOffcanvas),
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
                            HomeControlPanel(
                              filteredCount: filteredItems.length,
                              totalCount: _controller.items.length,
                              colorScheme: colorScheme,
                              searchController: _searchController,
                              onSearchChanged: _controller.setSearchQuery,
                              onClearSearch: () {
                                _searchController.clear();
                                _controller.setSearchQuery('');
                              },
                              statusFilter: _controller.statusFilter,
                              onSelectStatus: _controller.setStatusFilter,
                              statusLabelBuilder: _controller.labelStatusFilter,
                              sortFilter: _controller.sortFilter,
                              onSelectSort: _controller.setSortFilter,
                              sortLabelBuilder: _controller.labelSortFilter,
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
