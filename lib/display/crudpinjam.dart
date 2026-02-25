import 'package:flutter/material.dart';
import 'package:portaldata/display/peminjaman.dart';

Future<PeminjamanItem?> showTambahPinjamDialog(BuildContext context) {
  return showModalBottomSheet<PeminjamanItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _TambahPinjamSheet(),
  );
}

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

class _TambahPinjamSheet extends StatefulWidget {
  const _TambahPinjamSheet();

  @override
  State<_TambahPinjamSheet> createState() => _TambahPinjamSheetState();
}

class _TambahPinjamSheetState extends State<_TambahPinjamSheet> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _barangController = TextEditingController();
  DateTime? _selectedDate = DateTime.now();
  bool _isTodaySelected = true;
  String? _tanggalError;

  @override
  void dispose() {
    _namaController.dispose();
    _barangController.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      setState(() {
        _tanggalError = 'Tanggal wajib dipilih';
      });
      return;
    }

    Navigator.of(context).pop(
      PeminjamanItem(
        nama: _namaController.text.trim(),
        barang: _barangController.text.trim(),
        tanggal: _formatDate(_selectedDate!),
      ),
    );
  }

  Future<void> _pickManualDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
    );

    if (picked == null) return;
    setState(() {
      _isTodaySelected = false;
      _selectedDate = picked;
      _tanggalError = null;
    });
  }

  void _pickToday() {
    setState(() {
      _isTodaySelected = true;
      _selectedDate = DateTime.now();
      _tanggalError = null;
    });
  }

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
                  const Text(
                    'Tambah Peminjaman',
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
                          selected: _isTodaySelected,
                          onSelected: (_) => _pickToday(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Pilih tanggal'),
                          selected: !_isTodaySelected,
                          onSelected: (_) => _pickManualDate(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _isTodaySelected ? null : _pickManualDate,
                    child: InputDecorator(
                      decoration: _inputDecoration('Tanggal terpilih'),
                      child: Text(
                        _selectedDate == null
                            ? 'Belum dipilih'
                            : _formatDate(_selectedDate!),
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedDate == null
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
                          child: const Text('Simpan'),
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
