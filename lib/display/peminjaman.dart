import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:portaldata/l10n/generated/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

class PeminjamanItem {
  const PeminjamanItem({
    this.hiveKey,
    required this.nama,
    this.nomorWa = '',
    required this.barang,
    required this.tanggal,
    this.tanggalPengembalian = '',
    this.status = 'Dipinjam',
  });

  final dynamic hiveKey;
  final String nama;
  final String nomorWa;
  final String barang;
  final String tanggal;
  final String tanggalPengembalian;
  final String status;

  // Mengecek apakah status item sudah dikembalikan.
  bool get sudahDikembalikan => status == 'Dikembalikan';

  // Mengecek apakah item memiliki rencana tanggal pengembalian.
  bool get punyaTanggalPengembalian => tanggalPengembalian.trim().isNotEmpty;

  // Membuat salinan item dengan data tertentu yang diperbarui.
  PeminjamanItem copyWith({
    dynamic hiveKey,
    String? nama,
    String? nomorWa,
    String? barang,
    String? tanggal,
    String? tanggalPengembalian,
    String? status,
  }) {
    return PeminjamanItem(
      hiveKey: hiveKey ?? this.hiveKey,
      nama: nama ?? this.nama,
      nomorWa: nomorWa ?? this.nomorWa,
      barang: barang ?? this.barang,
      tanggal: tanggal ?? this.tanggal,
      tanggalPengembalian: tanggalPengembalian ?? this.tanggalPengembalian,
      status: status ?? this.status,
    );
  }

  // Mengubah objek item ke bentuk map agar bisa disimpan di Hive.
  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'nomorWa': nomorWa,
      'barang': barang,
      'tanggal': tanggal,
      'tanggalPengembalian': tanggalPengembalian,
      'status': status,
    };
  }

  // Membuat objek item dari data map yang dibaca dari penyimpanan.
  factory PeminjamanItem.fromMap(Map<dynamic, dynamic> map) {
    return PeminjamanItem(
      nama: (map['nama'] ?? '').toString(),
      nomorWa: (map['nomorWa'] ?? '').toString(),
      barang: (map['barang'] ?? '').toString(),
      tanggal: (map['tanggal'] ?? '').toString(),
      tanggalPengembalian: (map['tanggalPengembalian'] ?? '').toString(),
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
    required this.onEditItem,
  });

  final List<PeminjamanItem> items;
  final ValueChanged<PeminjamanItem> onTapItem;
  final ValueChanged<PeminjamanItem> onDeleteItem;
  final ValueChanged<PeminjamanItem> onEditItem;

  // Memetakan singkatan bulan Indonesia/umum ke angka bulan agar tanggal teks bisa diparse.
  static const Map<String, int> _monthMap = {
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

  // Mengubah teks tanggal format `dd MMM yyyy` menjadi objek DateTime.
  DateTime? _parseTanggalLokal(String value) {
    final bagian = value.trim().split(RegExp(r'\s+'));
    if (bagian.length != 3) {
      return null;
    }

    final hari = int.tryParse(bagian[0]);
    final bulan = _monthMap[bagian[1].toLowerCase()];
    final tahun = int.tryParse(bagian[2]);
    if (hari == null || bulan == null || tahun == null) {
      return null;
    }

    return DateTime(tahun, bulan, hari);
  }

  // Menghitung label dan warna sisa waktu berdasarkan tanggal pengembalian.
  _SisaWaktuInfo _hitungSisaWaktu(PeminjamanItem item, AppLocalizations l10n) {
    if (!item.punyaTanggalPengembalian) {
      return const _SisaWaktuInfo(label: '-', color: Color(0xFF64748B));
    }

    if (item.sudahDikembalikan) {
      return _SisaWaktuInfo(
        label: l10n.alreadyReturned,
        color: const Color(0xFF1A6A39),
      );
    }

    final jatuhTempo = _parseTanggalLokal(item.tanggalPengembalian);
    if (jatuhTempo == null) {
      return _SisaWaktuInfo(
        label: l10n.invalidDateFormat,
        color: const Color(0xFFB45309),
      );
    }

    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final jatuhTempoDate = DateTime(
      jatuhTempo.year,
      jatuhTempo.month,
      jatuhTempo.day,
    );
    final selisihHari = jatuhTempoDate.difference(hariIni).inDays;

    if (selisihHari > 0) {
      return _SisaWaktuInfo(
        label: l10n.daysRemaining(selisihHari),
        color: selisihHari <= 2
            ? const Color(0xFFB45309)
            : const Color(0xFF2563EB),
      );
    }

    if (selisihHari == 0) {
      return _SisaWaktuInfo(
        label: l10n.dueToday,
        color: const Color(0xFFB45309),
      );
    }

    return _SisaWaktuInfo(
      label: l10n.daysLate(selisihHari.abs()),
      color: const Color(0xFFB91C1C),
    );
  }

  // Menyaring nomor agar sesuai format URL WhatsApp: hanya angka dengan awalan negara.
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

  // Membuka WhatsApp eksternal untuk menghubungi peminjam berdasarkan nomor pada item.
  Future<void> _hubungiViaWa(BuildContext context, PeminjamanItem item) async {
    final l10n = AppLocalizations.of(context)!;
    // Menampilkan info jika nomor belum diisi sehingga pengguna tahu alasan gagal.
    if (item.nomorWa.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.waNumberMissing)));
      return;
    }

    // Menyiapkan URL wa.me dengan nomor terstandar dan pesan pembuka singkat.
    final nomorSiapPakai = _normalisasiNomorWa(item.nomorWa);
    final pesan = Uri.encodeComponent(
      'Halo ${item.nama}, pengingat peminjaman "${item.barang}".',
    );
    final uri = Uri.parse('https://wa.me/$nomorSiapPakai?text=$pesan');

    // Meluncurkan WhatsApp lalu memberi notifikasi jika aplikasi tidak tersedia.
    try {
      final berhasil = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!berhasil && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.waUnavailable)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.waOpenFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Menampilkan placeholder saat data peminjaman kosong.
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 42,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.emptyBorrowTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.emptyBorrowDesc,
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      );
    }

    // Menampilkan daftar peminjaman dengan aksi swipe untuk hapus.
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: items.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        // Menormalkan teks status agar tampilan badge konsisten.
        final normalizedStatus = item.status
            .replaceAll(RegExp(r'\s+'), '')
            .toLowerCase();
        final dipinjam = normalizedStatus == 'dipinjam';
        final statusLabel = dipinjam
            ? l10n.statusDipinjam
            : l10n.statusDikembalikan;
        final sisaWaktuInfo = _hitungSisaWaktu(item, l10n);
        // Menentukan teks sisa waktu agar item yang sudah kembali tidak menampilkan awalan "Sisa waktu".
        final sisaWaktuLabel = item.sudahDikembalikan
            ? l10n.alreadyReturned
            : l10n.remainingTimePrefix(sisaWaktuInfo.label);

        return Slidable(
          key: ValueKey(item.hiveKey ?? '${item.nama}-${item.tanggal}-$index'),
          closeOnScroll: true,
          endActionPane: ActionPane(
            motion: const ScrollMotion(),
            extentRatio: 0.12,
            children: [
              CustomSlidableAction(
                onPressed: (_) => onDeleteItem(item),
                backgroundColor: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(16),
                // Menghapus padding bawaan agar titik tengah ikon presisi di panel aksi.
                padding: EdgeInsets.zero,
                child: Center(
                  // Menggeser tipis ke kiri untuk kompensasi bentuk sudut kanan yang membulat.
                  child: Transform.translate(
                    offset: Offset(0, 0),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          child: InkWell(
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Menggunakan mode ringkas saat lebar kartu kecil agar teks tidak saling berebut ruang.
                  final isCompactCard = constraints.maxWidth < 360;

                  // Membangun kolom status + tombol hubungi yang dipakai oleh mode normal dan ringkas.
                  final actionSection = SizedBox(
                    width: isCompactCard ? 130 : 116,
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
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 30,
                          child: OutlinedButton.icon(
                            // Menjalankan aksi hubungi peminjam melalui aplikasi WhatsApp.
                            onPressed: () => _hubungiViaWa(context, item),
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 14,
                            ),
                            label: Text(
                              l10n.contact,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              foregroundColor: const Color(0xFF0F766E),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          height: 30,
                          child: OutlinedButton.icon(
                            // Menjalankan aksi edit data peminjaman untuk item aktif.
                            onPressed: () => onEditItem(item),
                            icon: const Icon(Icons.edit_outlined, size: 14),
                            label: Text(
                              l10n.edit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              foregroundColor: const Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  // Menampilkan mode bertumpuk untuk layar HP agar informasi utama lebih mudah dibaca.
                  if (isCompactCard) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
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
                              child: _InfoSection(
                                item: item,
                                sisaWaktuLabel: sisaWaktuLabel,
                                sisaWaktuColor: sisaWaktuInfo.color,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: actionSection,
                        ),
                      ],
                    );
                  }

                  // Menampilkan mode sejajar untuk layar yang lebih lebar.
                  return Row(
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
                        child: _InfoSection(
                          item: item,
                          sisaWaktuLabel: sisaWaktuLabel,
                          sisaWaktuColor: sisaWaktuInfo.color,
                        ),
                      ),
                      const SizedBox(width: 10),
                      actionSection,
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({
    required this.item,
    required this.sisaWaktuLabel,
    required this.sisaWaktuColor,
  });

  final PeminjamanItem item;
  final String sisaWaktuLabel;
  final Color sisaWaktuColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Mengelompokkan informasi utama peminjaman agar bisa dipakai ulang pada mode layout berbeda.
    return Column(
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
        Text(
          item.barang,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.borrowDatePrefix(item.tanggal),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          item.punyaTanggalPengembalian
              ? l10n.returnDatePrefix(item.tanggalPengembalian)
              : l10n.returnDateNone,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          sisaWaktuLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: sisaWaktuColor,
          ),
        ),
      ],
    );
  }
}

class _SisaWaktuInfo {
  const _SisaWaktuInfo({required this.label, required this.color});

  final String label;
  final Color color;
}
