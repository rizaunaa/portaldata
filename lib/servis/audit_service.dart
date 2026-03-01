import 'package:hive_flutter/hive_flutter.dart';

class AuditEntry {
  const AuditEntry({
    required this.timestampIso,
    required this.action,
    required this.description,
  });

  final String timestampIso;
  final String action;
  final String description;

  // Mengubah objek log ke map agar bisa disimpan di Hive.
  Map<String, dynamic> toMap() {
    return {
      'timestampIso': timestampIso,
      'action': action,
      'description': description,
    };
  }

  // Membuat objek log dari map yang dibaca dari Hive.
  factory AuditEntry.fromMap(Map<dynamic, dynamic> map) {
    return AuditEntry(
      timestampIso: (map['timestampIso'] ?? '').toString(),
      action: (map['action'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
    );
  }
}

class AuditService {
  AuditService._();

  static final AuditService instance = AuditService._();
  static const String _boxName = 'audit_log_box';

  late final Box<Map> _box;
  bool _sudahInit = false;

  // Menginisialisasi box audit agar siap dipakai saat app berjalan.
  Future<void> init() async {
    // Menjaga agar inisialisasi tidak dijalankan berulang.
    if (_sudahInit) return;
    _box = await Hive.openBox<Map>(_boxName);
    _sudahInit = true;
  }

  // Menambahkan satu baris log audit untuk mencatat aksi penting user.
  Future<void> tambahLog({
    required String action,
    required String description,
  }) async {
    // Memastikan box audit siap sebelum menyimpan log.
    await init();
    await _box.add(
      AuditEntry(
        timestampIso: DateTime.now().toIso8601String(),
        action: action,
        description: description,
      ).toMap(),
    );
  }

  // Mengambil semua log audit dari yang terbaru ke yang terlama.
  List<AuditEntry> getAll() {
    // Mengembalikan list kosong jika init belum dilakukan.
    if (!_sudahInit) return const [];
    final result = <AuditEntry>[];
    // Melakukan parsing aman agar data rusak tidak membuat app gagal.
    for (final entry in _box.toMap().entries) {
      try {
        result.add(AuditEntry.fromMap(Map<dynamic, dynamic>.from(entry.value)));
      } catch (_) {
        // Mengabaikan baris log yang rusak.
      }
    }
    return result.reversed.toList();
  }
}
