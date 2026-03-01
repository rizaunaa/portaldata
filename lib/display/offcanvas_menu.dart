import 'package:flutter/material.dart';
import 'package:portaldata/l10n/generated/app_localizations.dart';

class OffcanvasMenu extends StatelessWidget {
  const OffcanvasMenu({
    super.key,
    required this.currentLocale,
    required this.onChangeLocale,
    required this.onWaMassal,
    required this.onBackupJson,
    required this.onRestoreJson,
    required this.onExportCsv,
    required this.onExportPdf,
    required this.onAuditTrail,
  });

  final Locale? currentLocale;
  final ValueChanged<Locale?> onChangeLocale;
  final Future<void> Function() onWaMassal;
  final Future<void> Function() onBackupJson;
  final Future<void> Function() onRestoreJson;
  final Future<void> Function() onExportCsv;
  final Future<void> Function() onExportPdf;
  final Future<void> Function() onAuditTrail;

  // Membangun panel offcanvas yang berisi pintasan aksi utama aplikasi.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Drawer(
      width: 300,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                l10n.menuQuickTitle,
                style: const TextStyle(
                  fontFamily: 'Arial',
                  fontSize: 20,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                l10n.menuQuickDesc,
                style: const TextStyle(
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
              label: l10n.menuWaMassal,
              onTap: onWaMassal,
            ),
            _OffcanvasActionTile(
              icon: Icons.backup_outlined,
              label: l10n.menuBackupJson,
              onTap: onBackupJson,
            ),
            _OffcanvasActionTile(
              icon: Icons.restore_page_outlined,
              label: l10n.menuRestoreJson,
              onTap: onRestoreJson,
            ),
            _OffcanvasActionTile(
              icon: Icons.table_chart_outlined,
              label: l10n.menuExportCsv,
              onTap: onExportCsv,
            ),
            _OffcanvasActionTile(
              icon: Icons.picture_as_pdf_outlined,
              label: l10n.menuExportPdf,
              onTap: onExportPdf,
            ),
            _OffcanvasActionTile(
              icon: Icons.history_edu_outlined,
              label: l10n.menuAuditTrail,
              onTap: onAuditTrail,
            ),
            const Divider(height: 1),
            _LanguageTile(
              currentLocale: currentLocale,
              onChangeLocale: onChangeLocale,
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.currentLocale,
    required this.onChangeLocale,
  });

  final Locale? currentLocale;
  final ValueChanged<Locale?> onChangeLocale;

  // Mengubah locale global aplikasi sesuai pilihan pengguna dari popup bahasa.
  void _onLanguageSelected(String value) {
    switch (value) {
      case 'system':
        onChangeLocale(null);
        return;
      case 'id':
        onChangeLocale(const Locale('id'));
        return;
      case 'en':
        onChangeLocale(const Locale('en'));
        return;
    }
  }

  // Mengubah nilai locale saat ini menjadi key popup agar item aktif bisa ditandai.
  String _currentLanguageKey() {
    final code = currentLocale?.languageCode;
    if (code == 'id') return 'id';
    if (code == 'en') return 'en';
    return 'system';
  }

  // Membangun tile pemilih bahasa untuk mengganti locale secara langsung dari offcanvas.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentKey = _currentLanguageKey();
    return ListTile(
      leading: const Icon(Icons.language_rounded),
      title: Text(
        l10n.menuLanguageTitle,
        style: const TextStyle(fontFamily: 'Arial'),
      ),
      trailing: PopupMenuButton<String>(
        initialValue: currentKey,
        onSelected: _onLanguageSelected,
        itemBuilder: (context) => [
          PopupMenuItem<String>(
            value: 'system',
            child: Text(l10n.menuLanguageSystem),
          ),
          PopupMenuItem<String>(value: 'id', child: Text(l10n.menuLanguageId)),
          PopupMenuItem<String>(value: 'en', child: Text(l10n.menuLanguageEn)),
        ],
        child: Chip(
          label: Text(
            currentKey == 'id'
                ? l10n.menuLanguageId
                : currentKey == 'en'
                ? l10n.menuLanguageEn
                : l10n.menuLanguageSystem,
            style: const TextStyle(fontFamily: 'Arial', fontSize: 12),
          ),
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
