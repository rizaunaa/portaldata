import 'package:flutter/material.dart';

class PeminjamanItem {
  const PeminjamanItem({
    required this.nama,
    required this.barang,
    required this.tanggal,
    this.status = 'Dipinjam',
  });

  final String nama;
  final String barang;
  final String tanggal;
  final String status;
}

class PeminjamanList extends StatelessWidget {
  const PeminjamanList({
    super.key,
    required this.items,
  });

  final List<PeminjamanItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada data peminjaman',
          style: TextStyle(fontSize: 16, color: Colors.black54),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: items.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final dipinjam = item.status == 'Dipinjam';

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F7F7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE3E3E3)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nama,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.barang} - ${item.tanggal}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: dipinjam
                      ? const Color(0xFFFEF4D8)
                      : const Color(0xFFDFF6E6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.status,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: dipinjam
                        ? const Color(0xFF8A6200)
                        : const Color(0xFF1A6A39),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
