import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:portaldata/display/peminjaman.dart';

enum StatusFilter { semua, dipinjam, dikembalikan, terlambat }

enum SortFilter { terbaru, jatuhTempoTerdekat, jatuhTempoTerjauh, namaAZ }

class HomeController extends ChangeNotifier {
  // Memetakan singkatan bulan Indonesia/umum ke angka bulan untuk parsing tanggal teks.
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

  final List<PeminjamanItem> _items = [];
  bool _isLoading = true;
  StatusFilter _statusFilter = StatusFilter.semua;
  SortFilter _sortFilter = SortFilter.terbaru;
  String _searchQuery = '';

  // Mengembalikan daftar item asli dalam bentuk read-only.
  UnmodifiableListView<PeminjamanItem> get items =>
      UnmodifiableListView(_items);

  // Mengembalikan status loading halaman.
  bool get isLoading => _isLoading;

  // Mengembalikan filter status yang sedang aktif.
  StatusFilter get statusFilter => _statusFilter;

  // Mengembalikan mode urut data yang sedang aktif.
  SortFilter get sortFilter => _sortFilter;

  // Mengembalikan query pencarian yang sedang aktif.
  String get searchQuery => _searchQuery;

  // Mengubah status loading dan memberi tahu UI.
  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // Mengganti seluruh item list dengan data terbaru dari storage.
  void setItems(List<PeminjamanItem> values) {
    _items
      ..clear()
      ..addAll(values);
    notifyListeners();
  }

  // Menambahkan satu item baru di bagian atas daftar.
  void insertItem(PeminjamanItem value) {
    _items.insert(0, value);
    notifyListeners();
  }

  // Memperbarui item berdasarkan hive key agar sinkron dengan storage.
  void updateItemByHiveKey(dynamic hiveKey, PeminjamanItem updated) {
    final index = _items.indexWhere((e) => e.hiveKey == hiveKey);
    if (index == -1) return;
    _items[index] = updated;
    notifyListeners();
  }

  // Menghapus item dari daftar berdasarkan hive key.
  void removeItemByHiveKey(dynamic hiveKey) {
    _items.removeWhere((e) => e.hiveKey == hiveKey);
    notifyListeners();
  }

  // Mengubah query pencarian dan memicu pembaruan daftar.
  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    notifyListeners();
  }

  // Mengubah status filter aktif.
  void setStatusFilter(StatusFilter value) {
    _statusFilter = value;
    notifyListeners();
  }

  // Mengubah mode urut aktif.
  void setSortFilter(SortFilter value) {
    _sortFilter = value;
    notifyListeners();
  }

  // Mengubah teks tanggal format `dd MMM yyyy` menjadi DateTime.
  DateTime? parseTanggalLokal(String value) {
    final bagian = value.trim().split(RegExp(r'\s+'));
    if (bagian.length != 3) return null;
    final hari = int.tryParse(bagian[0]);
    final bulan = _monthMap[bagian[1].toLowerCase()];
    final tahun = int.tryParse(bagian[2]);
    if (hari == null || bulan == null || tahun == null) return null;
    return DateTime(tahun, bulan, hari);
  }

  // Mengecek apakah item sudah lewat tanggal pengembalian dan belum dikembalikan.
  bool isTerlambat(PeminjamanItem item) {
    if (item.sudahDikembalikan || !item.punyaTanggalPengembalian) return false;
    final jatuhTempo = parseTanggalLokal(item.tanggalPengembalian);
    if (jatuhTempo == null) return false;
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);
    final tanggalTempo = DateTime(
      jatuhTempo.year,
      jatuhTempo.month,
      jatuhTempo.day,
    );
    return tanggalTempo.isBefore(hariIni);
  }

  // Menghasilkan daftar item yang sudah diproses pencarian, filter status, dan sorting.
  List<PeminjamanItem> get filteredItems {
    // Menyaring item berdasar query teks pengguna.
    final filtered = _items.where((item) {
      if (_searchQuery.isEmpty) return true;
      final gabungan =
          '${item.nama} ${item.barang} ${item.tanggal} ${item.tanggalPengembalian}'
              .toLowerCase();
      return gabungan.contains(_searchQuery);
    }).toList();

    // Menyaring item berdasar status chip yang dipilih pengguna.
    final byStatus = filtered.where((item) {
      switch (_statusFilter) {
        case StatusFilter.semua:
          return true;
        case StatusFilter.dipinjam:
          return !item.sudahDikembalikan;
        case StatusFilter.dikembalikan:
          return item.sudahDikembalikan;
        case StatusFilter.terlambat:
          return isTerlambat(item);
      }
    }).toList();

    // Mengurutkan data sesuai pilihan user agar daftar lebih mudah diprioritaskan.
    switch (_sortFilter) {
      case SortFilter.terbaru:
        return byStatus;
      case SortFilter.namaAZ:
        byStatus.sort(
          (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
        );
        return byStatus;
      case SortFilter.jatuhTempoTerdekat:
        byStatus.sort((a, b) {
          final aDate = parseTanggalLokal(a.tanggalPengembalian);
          final bDate = parseTanggalLokal(b.tanggalPengembalian);
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return aDate.compareTo(bDate);
        });
        return byStatus;
      case SortFilter.jatuhTempoTerjauh:
        byStatus.sort((a, b) {
          final aDate = parseTanggalLokal(a.tanggalPengembalian);
          final bDate = parseTanggalLokal(b.tanggalPengembalian);
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        });
        return byStatus;
    }
  }

  // Mengembalikan label status untuk ditampilkan pada ChoiceChip.
  String labelStatusFilter(StatusFilter value) {
    switch (value) {
      case StatusFilter.semua:
        return 'Semua';
      case StatusFilter.dipinjam:
        return 'Dipinjam';
      case StatusFilter.dikembalikan:
        return 'Dikembalikan';
      case StatusFilter.terlambat:
        return 'Terlambat';
    }
  }

  // Mengembalikan label sort untuk ditampilkan di tombol popup.
  String labelSortFilter(SortFilter value) {
    switch (value) {
      case SortFilter.terbaru:
        return 'Terbaru';
      case SortFilter.jatuhTempoTerdekat:
        return 'Tempo terdekat';
      case SortFilter.jatuhTempoTerjauh:
        return 'Tempo terjauh';
      case SortFilter.namaAZ:
        return 'Nama A-Z';
    }
  }
}
