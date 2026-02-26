import 'package:flutter/material.dart';

class PeminjamanItem {
  const PeminjamanItem({
    this.hiveKey,
    required this.nama,
    required this.barang,
    required this.tanggal,
    this.status = 'Dipinjam',
  });

  final dynamic hiveKey;
  final String nama;
  final String barang;
  final String tanggal;
  final String status;

  bool get sudahDikembalikan => status == 'Dikembalikan';

  PeminjamanItem copyWith({
    dynamic hiveKey,
    String? nama,
    String? barang,
    String? tanggal,
    String? status,
  }) {
    return PeminjamanItem(
      hiveKey: hiveKey ?? this.hiveKey,
      nama: nama ?? this.nama,
      barang: barang ?? this.barang,
      tanggal: tanggal ?? this.tanggal,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'barang': barang,
      'tanggal': tanggal,
      'status': status,
    };
  }

  factory PeminjamanItem.fromMap(Map<dynamic, dynamic> map) {
    return PeminjamanItem(
      nama: (map['nama'] ?? '').toString(),
      barang: (map['barang'] ?? '').toString(),
      tanggal: (map['tanggal'] ?? '').toString(),
      status: (map['status'] ?? 'Dipinjam').toString(),
    );
  }
}

class PeminjamanList extends StatelessWidget {
  const PeminjamanList({
    super.key,
    required this.items,
    required this.onTapItem,
    required this.onDeleteItem,
  });

  final List<PeminjamanItem> items;
  final ValueChanged<PeminjamanItem> onTapItem;
  final ValueChanged<PeminjamanItem> onDeleteItem;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.inventory_2_outlined,
              size: 42,
              color: Color(0xFF94A3B8),
            ),
            SizedBox(height: 10),
            Text(
              'Belum ada data peminjaman',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Tekan tombol + untuk menambahkan data baru',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: items.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = items[index];
            // Menormalkan teks status agar tampilan konsisten.
            final normalizedStatus =
                item.status.replaceAll(RegExp(r'\s+'), '').toLowerCase();
            final dipinjam = normalizedStatus == 'dipinjam';
            final statusLabel = dipinjam ? 'Dipinjam' : 'Dikembalikan';

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onTapItem(item),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8ECF2)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D0F172A),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nama,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.barang,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tgl pinjam: ${item.tanggal}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Menjaga posisi badge dan tombol hapus tetap sejajar antar kartu.
                SizedBox(
                  width: 120,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: dipinjam
                              ? const Color(0xFFFEF4D8)
                              : const Color(0xFFDFF6E6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: dipinjam
                                ? const Color(0xFF8A6200)
                                : const Color(0xFF1A6A39),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      IconButton(
                        tooltip: 'Hapus data',
                        onPressed: () => onDeleteItem(item),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ],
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
