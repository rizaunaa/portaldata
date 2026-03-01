import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:portaldata/display/peminjaman.dart';

class BackupLaporanService {
  BackupLaporanService._();

  static final BackupLaporanService instance = BackupLaporanService._();

  // Memetakan singkatan bulan Indonesia/umum ke angka bulan agar tanggal teks dapat diproses.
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

  // Mengekspor seluruh data ke file JSON backup dan mengembalikan path hasil file.
  Future<String> exportBackupJson(List<PeminjamanItem> items) async {
    // Menyusun isi backup hanya dari data bisnis tanpa hive key internal.
    final payload = items.map((item) => item.toMap()).toList();
    final content = const JsonEncoder.withIndent('  ').convert(payload);
    final directory = await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final file = File(
      '${directory.path}/backup_peminjaman_${now.year}${_two(now.month)}${_two(now.day)}_${_two(now.hour)}${_two(now.minute)}.json',
    );
    // Menulis file backup agar bisa dipakai untuk restore di kemudian hari.
    await file.writeAsString(content);
    return file.path;
  }

  // Membaca file backup JSON lalu mengubahnya menjadi list item peminjaman.
  Future<List<PeminjamanItem>> importBackupJson(String path) async {
    final file = File(path);
    // Melempar error jika file tidak ada agar caller bisa menampilkan pesan yang tepat.
    if (!await file.exists()) {
      throw Exception('File backup tidak ditemukan.');
    }
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw Exception('Format file backup tidak valid.');
    }

    final result = <PeminjamanItem>[];
    // Parsing aman setiap baris item agar restore tetap jalan walau sebagian data rusak.
    for (final row in decoded) {
      if (row is Map) {
        result.add(
          PeminjamanItem.fromMap(
            Map<dynamic, dynamic>.from(row),
          ).copyWith(hiveKey: null),
        );
      }
    }
    return result;
  }

  // Mengekspor laporan CSV bulanan berdasarkan bulan dan tahun yang dipilih.
  Future<String> exportCsvBulanan({
    required List<PeminjamanItem> items,
    required int month,
    required int year,
  }) async {
    final filtered = _filterByMonthYear(items, month: month, year: year);
    final rows = <String>[
      'Nama,No WA,Barang,Tanggal Pinjam,Tanggal Pengembalian,Status',
    ];

    // Menambahkan tiap item sebagai baris CSV dengan escaping sederhana untuk koma/dobel quote.
    for (final item in filtered) {
      rows.add(
        [
          _escapeCsv(item.nama),
          _escapeCsv(item.nomorWa),
          _escapeCsv(item.barang),
          _escapeCsv(item.tanggal),
          _escapeCsv(item.tanggalPengembalian),
          _escapeCsv(item.status),
        ].join(','),
      );
    }

    final directory = await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/laporan_peminjaman_${year}_${_two(month)}.csv',
    );
    // Menyimpan isi CSV agar bisa dibuka lewat spreadsheet.
    await file.writeAsString(rows.join('\n'));
    return file.path;
  }

  // Mengekspor laporan PDF bulanan dalam format tabel ringkas.
  Future<String> exportPdfBulanan({
    required List<PeminjamanItem> items,
    required int month,
    required int year,
  }) async {
    final filtered = _filterByMonthYear(items, month: month, year: year);
    final doc = pw.Document();
    final monthLabel = '$year-${_two(month)}';

    // Menyusun dokumen PDF sederhana yang mudah dibaca di perangkat mobile/desktop.
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return [
            pw.Text(
              'Laporan Peminjaman Bulan $monthLabel',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16),
            ),
            pw.SizedBox(height: 8),
            pw.Text('Total data: ${filtered.length}'),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headers: const [
                'Nama',
                'Barang',
                'Pinjam',
                'Kembalikan',
                'Status',
              ],
              data: filtered
                  .map(
                    (item) => [
                      item.nama,
                      item.barang,
                      item.tanggal,
                      item.tanggalPengembalian,
                      item.status,
                    ],
                  )
                  .toList(),
            ),
          ];
        },
      ),
    );

    final directory = await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/laporan_peminjaman_${year}_${_two(month)}.pdf',
    );
    // Menulis file PDF agar bisa dibagikan atau diarsipkan.
    await file.writeAsBytes(await doc.save());
    return file.path;
  }

  // Memilih data yang tanggal pinjamnya berada di bulan dan tahun target laporan.
  List<PeminjamanItem> _filterByMonthYear(
    List<PeminjamanItem> items, {
    required int month,
    required int year,
  }) {
    return items.where((item) {
      final parsed = _parseTanggalLokal(item.tanggal);
      if (parsed == null) return false;
      return parsed.month == month && parsed.year == year;
    }).toList();
  }

  // Mengubah teks tanggal `dd MMM yyyy` menjadi DateTime.
  DateTime? _parseTanggalLokal(String value) {
    final bagian = value.trim().split(RegExp(r'\s+'));
    if (bagian.length != 3) return null;
    final day = int.tryParse(bagian[0]);
    final year = int.tryParse(bagian[2]);
    final month = _monthMap[bagian[1].toLowerCase()];
    if (day == null || year == null || month == null) return null;
    return DateTime(year, month, day);
  }

  // Melakukan escaping karakter CSV agar nilai berisi koma tetap aman.
  String _escapeCsv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  // Mengubah angka menjadi dua digit untuk penamaan file yang konsisten.
  String _two(int value) {
    return value.toString().padLeft(2, '0');
  }
}
