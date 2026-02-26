import 'package:flutter/material.dart';
import 'package:portaldata/display/peminjaman.dart';

// Menampilkan dialog untuk melihat dan mengubah status pengembalian item.
Future<bool?> showStatusPeminjamanDialog(
  BuildContext context,
  PeminjamanItem item,
) {
  bool sudahDikembalikan = item.sudahDikembalikan;
  return showDialog<bool>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Status Peminjaman'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Peminjam: ${item.nama}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Barang: ${item.barang}',
                        style: const TextStyle(color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.nomorWa.trim().isNotEmpty
                            ? 'WhatsApp: ${item.nomorWa}'
                            : 'WhatsApp: -',
                        style: const TextStyle(color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tanggal pinjam: ${item.tanggal}',
                        style: const TextStyle(color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.punyaTanggalPengembalian
                            ? 'Rencana pengembalian: ${item.tanggalPengembalian}'
                            : 'Rencana pengembalian: -',
                        style: const TextStyle(color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Status saat ini: ${item.status}',
                        style: const TextStyle(color: Color(0xFF334155)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sudah dikembalikan'),
                  value: sudahDikembalikan,
                  onChanged: (value) {
                    setStateDialog(() {
                      sudahDikembalikan = value ?? false;
                    });
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, sudahDikembalikan),
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      );
    },
  );
}
