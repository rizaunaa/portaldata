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
import 'package:portaldata/l10n/generated/app_localizations.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.currentLocale,
    required this.onChangeLocale,
  });

  final Locale? currentLocale;
  final ValueChanged<Locale?> onChangeLocale;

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
    final l10n = AppLocalizations.of(context)!;
    // Menampilkan prefix Error agar pengguna paham bahwa aksi gagal.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.errorPrefix(message))));
  }

  // Mengambil semua data peminjaman dari penyimpanan lokal.
  Future<void> _loadItems() async {
    try {
      final savedItems = await _actions.loadItems();
      _controller.setItems(savedItems);
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error saat baca data gagal.
        _showError(l10n.msgLoadFailed);
      }
      // Menampilkan notifikasi error saat baca data gagal.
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
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error saat proses tambah gagal.
        _showError(l10n.msgAddFailed);
      }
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
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error saat proses edit gagal.
        _showError(l10n.msgEditFailed);
      }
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
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error saat update status gagal.
        _showError(l10n.msgStatusFailed);
      }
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
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error saat proses hapus gagal.
        _showError(l10n.msgDeleteFailed);
      }
      await _actions.logError(action: 'ERROR HAPUS', error: e);
    }
  }

  // Mengirim reminder WA massal untuk item H-1, H, dan terlambat.
  Future<void> _kirimReminderWaMassal() async {
    try {
      final l10n = AppLocalizations.of(context)!;
      // Mendelegasikan proses WA massal ke service agar logika bisnis tidak menumpuk di UI.
      final berhasil = await _actions.kirimWaMassal(
        items: _controller.items,
        controller: _controller,
      );
      if (!mounted) return;
      if (berhasil == 0) {
        _showInfo(l10n.msgNoWaCandidate);
      } else {
        _showInfo(l10n.msgWaMassalDone(berhasil));
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error jika proses WA massal gagal total.
        _showError(l10n.msgWaMassalFailed);
      }
      await _actions.logError(action: 'ERROR WA MASSAL', error: e);
    }
  }

  // Mengekspor backup JSON dari seluruh data peminjaman saat ini.
  Future<void> _backupData() async {
    try {
      final l10n = AppLocalizations.of(context)!;
      // Meminta service membuat file backup JSON agar detail IO terisolasi dari layer UI.
      final path = await _actions.backupJson(_controller.items);
      _showInfo(l10n.msgBackupDone(path));
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error jika proses backup gagal.
        _showError(l10n.msgBackupFailed);
      }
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
      final l10n = AppLocalizations.of(context)!;
      _controller.setItems(saved);
      _showInfo(l10n.msgRestoreDone(saved.length));
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error jika restore gagal.
        _showError(l10n.msgRestoreFailed);
      }
      await _actions.logError(action: 'ERROR RESTORE', error: e);
    }
  }

  // Mengekspor laporan CSV untuk bulan berjalan berdasarkan tanggal pinjam.
  Future<void> _exportCsvBulanIni() async {
    try {
      final l10n = AppLocalizations.of(context)!;
      // Memicu export CSV bulan ini lewat service agar aturan laporan terpusat.
      final path = await _actions.exportCsvBulanIni(_controller.items);
      _showInfo(l10n.msgCsvDone(path));
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error jika export CSV gagal.
        _showError(l10n.msgCsvFailed);
      }
      await _actions.logError(action: 'ERROR CSV', error: e);
    }
  }

  // Mengekspor laporan PDF untuk bulan berjalan berdasarkan tanggal pinjam.
  Future<void> _exportPdfBulanIni() async {
    try {
      final l10n = AppLocalizations.of(context)!;
      // Memicu export PDF bulan ini lewat service agar aturan laporan terpusat.
      final path = await _actions.exportPdfBulanIni(_controller.items);
      _showInfo(l10n.msgPdfDone(path));
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        // Menampilkan notifikasi error jika export PDF gagal.
        _showError(l10n.msgPdfFailed);
      }
      await _actions.logError(action: 'ERROR PDF', error: e);
    }
  }

  // Menampilkan dialog sederhana berisi daftar log audit terbaru.
  Future<void> _lihatAuditTrail() async {
    // Mengambil data audit dari service agar sumber data konsisten.
    final logs = _actions.getAuditTrail();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.auditTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: logs.isEmpty
                ? Text(l10n.auditEmpty)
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
              child: Text(l10n.close),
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

  // Mengembalikan label status terlokalisasi untuk chip filter status.
  String _labelStatusFilter(AppLocalizations l10n, StatusFilter value) {
    switch (value) {
      case StatusFilter.semua:
        return l10n.statusSemua;
      case StatusFilter.dipinjam:
        return l10n.statusDipinjam;
      case StatusFilter.dikembalikan:
        return l10n.statusDikembalikan;
      case StatusFilter.terlambat:
        return l10n.statusTerlambat;
    }
  }

  // Mengembalikan label urut terlokalisasi untuk popup sort.
  String _labelSortFilter(AppLocalizations l10n, SortFilter value) {
    switch (value) {
      case SortFilter.terbaru:
        return l10n.sortTerbaru;
      case SortFilter.jatuhTempoTerdekat:
        return l10n.sortTempoTerdekat;
      case SortFilter.jatuhTempoTerjauh:
        return l10n.sortTempoTerjauh;
      case SortFilter.namaAZ:
        return l10n.sortNamaAZ;
    }
  }

  // Membangun tampilan utama halaman dashboard peminjaman.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final filteredItems = _controller.filteredItems;
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xFFF3F5F9),
          drawer: OffcanvasMenu(
            currentLocale: widget.currentLocale,
            onChangeLocale: widget.onChangeLocale,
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
                HomeTopBar(
                  title: l10n.dashboardTitle,
                  onOpenMenu: _openOffcanvas,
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
                            HomeControlPanel(
                              sectionTitle: l10n.borrowerSectionTitle,
                              searchHint: l10n.searchHint,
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
                              statusLabelBuilder: (value) =>
                                  _labelStatusFilter(l10n, value),
                              sortFilter: _controller.sortFilter,
                              onSelectSort: _controller.setSortFilter,
                              sortLabelBuilder: (value) =>
                                  _labelSortFilter(l10n, value),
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
