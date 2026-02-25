import 'package:hive_flutter/hive_flutter.dart';
import 'package:portaldata/display/peminjaman.dart';

class PeminjamanService {
  PeminjamanService._();

  static final PeminjamanService instance = PeminjamanService._();
  static const String _boxName = 'peminjaman_box';

  late final Box<Map> _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<Map>(_boxName);
  }

  List<PeminjamanItem> getAll() {
    final result = <PeminjamanItem>[];
    for (final entry in _box.toMap().entries) {
      try {
        result.add(
          PeminjamanItem.fromMap(Map<dynamic, dynamic>.from(entry.value))
              .copyWith(hiveKey: entry.key),
        );
      } catch (_) {
        // Skip corrupted/legacy rows to keep app usable.
      }
    }
    return result.reversed.toList();
  }

  Future<PeminjamanItem> add(PeminjamanItem item) async {
    final key = await _box.add(item.toMap());
    return item.copyWith(hiveKey: key);
  }

  Future<void> update(PeminjamanItem item) async {
    if (item.hiveKey == null) return;
    await _box.put(item.hiveKey, item.toMap());
  }

  Future<void> delete(PeminjamanItem item) async {
    if (item.hiveKey == null) return;
    await _box.delete(item.hiveKey);
  }
}
