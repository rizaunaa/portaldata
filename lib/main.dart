import 'package:flutter/material.dart';
import 'package:portaldata/display/crudpinjam.dart';
import 'package:portaldata/display/peminjaman.dart';
import 'package:portaldata/display/status_peminjaman_dialog.dart';
import 'package:portaldata/servis/pengingat_service.dart';
import 'package:portaldata/servis/peminjaman_service.dart';
import 'package:portaldata/splash.dart';

Future<void> main() async {
  // Menjalankan inisialisasi binding dan storage sebelum aplikasi dibuka.
  WidgetsFlutterBinding.ensureInitialized();
  await PeminjamanService.instance.init();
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

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Menyimpan daftar item peminjaman yang akan ditampilkan.
  final List<PeminjamanItem> _items = [];
  // Menandai status loading saat data awal sedang dibaca.
  bool _isLoading = true;

  // Memuat data saat halaman pertama kali dibuat.
  @override
  void initState() {
    super.initState();
    _loadItems();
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
    final result = await showTambahPinjamDialog(context);
    if (result == null) return;

    final saved = await PeminjamanService.instance.add(result);
    // Menjadwalkan pengingat H-1/H setelah item baru berhasil disimpan.
    await PengingatService.instance.jadwalkanPengingatUntukItem(saved);
    if (!mounted) return;

    setState(() {
      _items.insert(0, saved);
    });
  }

  // Membuka dialog status, lalu memperbarui status item jika disetujui.
  Future<void> _onTapItem(PeminjamanItem item) async {
    final shouldUpdate = await showStatusPeminjamanDialog(context, item);
    if (shouldUpdate != true) return;

    final updated = item.copyWith(status: 'Dikembalikan');
    await PeminjamanService.instance.update(updated);
    // Membatalkan pengingat karena item sudah dikembalikan.
    await PengingatService.instance.batalkanPengingatUntukItem(updated);
    if (!mounted) return;

    final index = _items.indexOf(item);
    if (index == -1) return;
    setState(() {
      _items[index] = updated;
    });
  }

  // Menampilkan konfirmasi hapus lalu menghapus item dari storage dan UI.
  Future<void> _onDeleteItem(PeminjamanItem item) async {
    final shouldDelete = await showHapusPinjamDialog(context, item);
    if (!shouldDelete) return;

    // Membatalkan pengingat terlebih dahulu agar notifikasi item terhapus tidak muncul lagi.
    await PengingatService.instance.batalkanPengingatUntukItem(item);
    await PeminjamanService.instance.delete(item);
    if (!mounted) return;

    setState(() {
      _items.remove(item);
    });
  }

  // Membangun tampilan utama halaman dashboard peminjaman.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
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
            const SizedBox(height: 11),
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCFCFD),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(36),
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
                                  '${_items.length}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          height: 1,
                          color: const Color(0xFFE6EAF0),
                        ),
                        Expanded(
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : PeminjamanList(
                                  items: _items,
                                  onTapItem: _onTapItem,
                                  onDeleteItem: _onDeleteItem,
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
