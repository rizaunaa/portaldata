import 'package:flutter/material.dart';
import 'package:portaldata/display/peminjaman.dart';

// Menampilkan bottom sheet untuk menambah data peminjaman baru.
Future<PeminjamanItem?> showTambahPinjamDialog(BuildContext context) {
  return showModalBottomSheet<PeminjamanItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _PinjamSheet(),
  );
}

// Menampilkan bottom sheet untuk mengedit data peminjaman yang sudah ada.
Future<PeminjamanItem?> showEditPinjamDialog(
  BuildContext context,
  PeminjamanItem item,
) {
  return showModalBottomSheet<PeminjamanItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PinjamSheet(initialItem: item),
  );
}

// Menampilkan dialog konfirmasi saat pengguna ingin menghapus data peminjaman.
Future<bool> showHapusPinjamDialog(
  BuildContext context,
  PeminjamanItem item,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Hapus Data'),
        content: Text(
          'Hapus data peminjaman "${item.nama}" untuk barang "${item.barang}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      );
    },
  );

  return result ?? false;
}

class _PinjamSheet extends StatefulWidget {
  const _PinjamSheet({this.initialItem});

  final PeminjamanItem? initialItem;

  // Membuat state untuk halaman form tambah peminjaman.
  @override
  State<_PinjamSheet> createState() => _PinjamSheetState();
}

class _PinjamSheetState extends State<_PinjamSheet> {
  // Menyimpan referensi form untuk proses validasi.
  final _formKey = GlobalKey<FormState>();
  // Menyimpan input nama peminjam.
  final _namaController = TextEditingController();
  // Menyimpan input nomor WhatsApp peminjam.
  final _nomorWaController = TextEditingController();
  // Menyimpan input nama/jenis barang.
  final _barangController = TextEditingController();
  // Menyimpan tanggal pinjam yang dipilih.
  DateTime? _selectedPinjamDate = DateTime.now();
  // Menandai apakah opsi "Hari ini" aktif untuk tanggal pinjam.
  bool _isTodayPinjamSelected = true;
  // Menyimpan tanggal rencana pengembalian.
  DateTime? _selectedPengembalianDate;
  // Menyimpan pilihan hari cepat (1/3/7/14/30), null jika manual.
  int? _selectedDurasiHari = 1;
  // Daftar opsi cepat untuk rencana pengembalian.
  static const List<int> _opsiDurasiHari = [1, 3, 7, 14, 30];
  // Menyimpan pesan error validasi tanggal pinjam.
  String? _tanggalError;
  // Menyimpan pesan error validasi tanggal pengembalian.
  String? _tanggalPengembalianError;

  // Mengisi nilai awal form agar tanggal pengembalian default langsung tersedia.
  @override
  void initState() {
    super.initState();
    // Mengisi field saat mode edit agar pengguna bisa memperbarui data lama.
    if (widget.initialItem != null) {
      final item = widget.initialItem!;
      _namaController.text = item.nama;
      _nomorWaController.text = item.nomorWa;
      _barangController.text = item.barang;
      final parsedPinjam = _parseTanggal(item.tanggal);
      final parsedKembali = _parseTanggal(item.tanggalPengembalian);
      _selectedPinjamDate = parsedPinjam ?? DateTime.now();
      _selectedPengembalianDate = parsedKembali;
      _isTodayPinjamSelected = false;
      _selectedDurasiHari = null;
      return;
    }

    _selectedPengembalianDate = _hitungTanggalPengembalian(
      _selectedPinjamDate,
      _selectedDurasiHari,
    );
  }

  // Melepas controller agar tidak terjadi memory leak.
  @override
  void dispose() {
    _namaController.dispose();
    _nomorWaController.dispose();
    _barangController.dispose();
    super.dispose();
  }

  // Memvalidasi bahwa input teks wajib terisi.
  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    return null;
  }

  // Memvalidasi format dasar nomor WhatsApp agar tidak mengandung karakter invalid.
  String? _validateNomorWa(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    final sanitized = value.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (sanitized.length < 10) return 'Nomor terlalu pendek';
    return null;
  }

  // Menghitung tanggal pengembalian berdasarkan tanggal pinjam + durasi hari.
  DateTime? _hitungTanggalPengembalian(DateTime? pinjamDate, int? durasiHari) {
    if (pinjamDate == null || durasiHari == null) return null;
    return pinjamDate.add(Duration(days: durasiHari));
  }

  // Mengubah teks tanggal format `dd MMM yyyy` menjadi DateTime untuk mode edit.
  DateTime? _parseTanggal(String value) {
    final bagian = value.trim().split(RegExp(r'\s+'));
    if (bagian.length != 3) return null;
    final day = int.tryParse(bagian[0]);
    final year = int.tryParse(bagian[2]);
    if (day == null || year == null) return null;

    const monthMap = <String, int>{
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
    final month = monthMap[bagian[1].toLowerCase()];
    if (month == null) return null;
    return DateTime(year, month, day);
  }

  // Menyimpan data baru setelah semua field valid.
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPinjamDate == null) {
      setState(() {
        _tanggalError = 'Tanggal wajib dipilih';
      });
      return;
    }
    if (_selectedPengembalianDate == null) {
      setState(() {
        _tanggalPengembalianError = 'Rencana pengembalian wajib dipilih';
      });
      return;
    }

    Navigator.of(context).pop(
      PeminjamanItem(
        hiveKey: widget.initialItem?.hiveKey,
        nama: _namaController.text.trim(),
        nomorWa: _nomorWaController.text.trim(),
        barang: _barangController.text.trim(),
        tanggal: _formatDate(_selectedPinjamDate!),
        tanggalPengembalian: _formatDate(_selectedPengembalianDate!),
        status: widget.initialItem?.status ?? 'Dipinjam',
      ),
    );
  }

  // Membuka date picker untuk memilih tanggal pinjam manual.
  Future<void> _pickManualDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedPinjamDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
    );

    if (picked == null) return;
    setState(() {
      _isTodayPinjamSelected = false;
      _selectedPinjamDate = picked;
      if (_selectedDurasiHari != null) {
        _selectedPengembalianDate = _hitungTanggalPengembalian(
          _selectedPinjamDate,
          _selectedDurasiHari,
        );
      }
      _tanggalError = null;
      _tanggalPengembalianError = null;
    });
  }

  // Mengatur tanggal pinjam menjadi hari ini.
  void _pickToday() {
    setState(() {
      _isTodayPinjamSelected = true;
      _selectedPinjamDate = DateTime.now();
      if (_selectedDurasiHari != null) {
        _selectedPengembalianDate = _hitungTanggalPengembalian(
          _selectedPinjamDate,
          _selectedDurasiHari,
        );
      }
      _tanggalError = null;
      _tanggalPengembalianError = null;
    });
  }

  // Mengatur rencana pengembalian menggunakan opsi cepat jumlah hari.
  void _pickDurasiCepat(int hari) {
    setState(() {
      _selectedDurasiHari = hari;
      _selectedPengembalianDate = _hitungTanggalPengembalian(
        _selectedPinjamDate,
        hari,
      );
      _tanggalPengembalianError = null;
    });
  }

  // Membuka date picker untuk memilih tanggal pengembalian secara manual.
  Future<void> _pickManualPengembalianDate() async {
    final now = DateTime.now();
    final initial = _selectedPengembalianDate ?? _selectedPinjamDate ?? now;
    final first = _selectedPinjamDate ?? DateTime(2020);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(now.year + 5),
    );

    if (picked == null) return;
    setState(() {
      _selectedDurasiHari = null;
      _selectedPengembalianDate = picked;
      _tanggalPengembalianError = null;
    });
  }

  // Mengubah objek tanggal menjadi format teks `dd MMM yyyy`.
  String _formatDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Membangun UI form tambah peminjaman.
  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.initialItem == null
                        ? 'Tambah Peminjaman'
                        : 'Edit Peminjaman',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _namaController,
                    validator: _required,
                    decoration: _inputDecoration('Nama Peminjam'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nomorWaController,
                    validator: _validateNomorWa,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration('Nomor WhatsApp'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _barangController,
                    validator: _required,
                    decoration: _inputDecoration('Barang'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tanggal',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Hari ini'),
                          selected: _isTodayPinjamSelected,
                          onSelected: (_) => _pickToday(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Pilih tanggal'),
                          selected: !_isTodayPinjamSelected,
                          onSelected: (_) => _pickManualDate(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: !_isTodayPinjamSelected ? _pickManualDate : null,
                    child: InputDecorator(
                      decoration: _inputDecoration('Tanggal terpilih'),
                      child: Text(
                        _selectedPinjamDate == null
                            ? 'Belum dipilih'
                            : _formatDate(_selectedPinjamDate!),
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedPinjamDate == null
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  if (_tanggalError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _tanggalError!,
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Rencana Pengembalian',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final hari in _opsiDurasiHari)
                        ChoiceChip(
                          label: Text('$hari hari'),
                          selected: _selectedDurasiHari == hari,
                          onSelected: (_) => _pickDurasiCepat(hari),
                        ),
                      ChoiceChip(
                        label: const Text('Atur manual'),
                        selected: _selectedDurasiHari == null,
                        onSelected: (_) => _pickManualPengembalianDate(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickManualPengembalianDate,
                    child: InputDecorator(
                      decoration: _inputDecoration(
                        'Tanggal pengembalian terpilih',
                      ),
                      child: Text(
                        _selectedPengembalianDate == null
                            ? 'Belum dipilih'
                            : _formatDate(_selectedPengembalianDate!),
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedPengembalianDate == null
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  if (_tanggalPengembalianError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _tanggalPengembalianError!,
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: Text(
                            widget.initialItem == null ? 'Simpan' : 'Perbarui',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Menyediakan gaya input yang konsisten untuk semua field form.
  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.4),
      ),
    );
  }
}
