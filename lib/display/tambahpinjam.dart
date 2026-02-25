import 'package:flutter/material.dart';
import 'package:portaldata/display/peminjaman.dart';

Future<PeminjamanItem?> showTambahPinjamDialog(BuildContext context) {
  return showDialog<PeminjamanItem>(
    context: context,
    builder: (_) => const TambahPinjamDialog(),
  );
}

class TambahPinjamDialog extends StatefulWidget {
  const TambahPinjamDialog({super.key});

  @override
  State<TambahPinjamDialog> createState() => _TambahPinjamDialogState();
}

class _TambahPinjamDialogState extends State<TambahPinjamDialog> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _barangController = TextEditingController();
  final _tanggalController = TextEditingController();

  @override
  void dispose() {
    _namaController.dispose();
    _barangController.dispose();
    _tanggalController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      PeminjamanItem(
        nama: _namaController.text.trim(),
        barang: _barangController.text.trim(),
        tanggal: _tanggalController.text.trim(),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Wajib diisi';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Pinjam'),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Peminjam',
                ),
                validator: _required,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _barangController,
                decoration: const InputDecoration(
                  labelText: 'Barang',
                ),
                validator: _required,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _tanggalController,
                decoration: const InputDecoration(
                  labelText: 'Tanggal',
                  hintText: 'Contoh: 25 Feb 2026',
                ),
                validator: _required,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
