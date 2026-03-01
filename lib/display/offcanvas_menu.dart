import 'package:flutter/material.dart';

class OffcanvasMenu extends StatelessWidget {
  const OffcanvasMenu({
    super.key,
    required this.onWaMassal,
    required this.onBackupJson,
    required this.onRestoreJson,
    required this.onExportCsv,
    required this.onExportPdf,
    required this.onAuditTrail,
  });

  final Future<void> Function() onWaMassal;
  final Future<void> Function() onBackupJson;
  final Future<void> Function() onRestoreJson;
  final Future<void> Function() onExportCsv;
  final Future<void> Function() onExportPdf;
  final Future<void> Function() onAuditTrail;

  // Membangun panel offcanvas yang berisi pintasan aksi utama aplikasi.
  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 300,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Menu Cepat',
                style: TextStyle(
                  fontFamily: 'Arial',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Akses fitur penting dari panel samping.',
                style: TextStyle(
                  fontFamily: 'Arial',
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            _OffcanvasActionTile(
              icon: Icons.notifications_active_outlined,
              label: 'WA Massal',
              onTap: onWaMassal,
            ),
            _OffcanvasActionTile(
              icon: Icons.backup_outlined,
              label: 'Backup JSON',
              onTap: onBackupJson,
            ),
            _OffcanvasActionTile(
              icon: Icons.restore_page_outlined,
              label: 'Restore JSON',
              onTap: onRestoreJson,
            ),
            _OffcanvasActionTile(
              icon: Icons.table_chart_outlined,
              label: 'Export CSV Bulan Ini',
              onTap: onExportCsv,
            ),
            _OffcanvasActionTile(
              icon: Icons.picture_as_pdf_outlined,
              label: 'Export PDF Bulan Ini',
              onTap: onExportPdf,
            ),
            _OffcanvasActionTile(
              icon: Icons.history_edu_outlined,
              label: 'Lihat Audit Trail',
              onTap: onAuditTrail,
            ),
          ],
        ),
      ),
    );
  }
}

class _OffcanvasActionTile extends StatelessWidget {
  const _OffcanvasActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Future<void> Function() onTap;

  // Menjalankan aksi menu setelah drawer ditutup agar transisi UI tetap halus.
  Future<void> _handleTap(BuildContext context) async {
    Navigator.pop(context);
    await onTap();
  }

  // Membangun satu baris aksi pada offcanvas.
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontFamily: 'Arial')),
      onTap: () => _handleTap(context),
    );
  }
}
