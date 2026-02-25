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
    for (final raw in _box.values) {
      try {
        result.add(
          PeminjamanItem.fromMap(Map<dynamic, dynamic>.from(raw)),
        );
      } catch (_) {
        // Skip corrupted/legacy rows to keep app usable.
      }
    }
    return result.reversed.toList();
  }

  Future<void> add(PeminjamanItem item) async {
    await _box.add(item.toMap());
  }
}
