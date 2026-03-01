// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'My Borrowed Items';

  @override
  String get dashboardTitle => 'Dashboard';

  @override
  String get menuQuickTitle => 'Quick Menu';

  @override
  String get menuQuickDesc => 'Access important features from the side panel.';

  @override
  String get menuWaMassal => 'Bulk WA';

  @override
  String get menuBackupJson => 'Backup JSON';

  @override
  String get menuRestoreJson => 'Restore JSON';

  @override
  String get menuExportCsv => 'Export This Month CSV';

  @override
  String get menuExportPdf => 'Export This Month PDF';

  @override
  String get menuAuditTrail => 'View Audit Trail';

  @override
  String get menuLanguageTitle => 'Language';

  @override
  String get menuLanguageSystem => 'Follow System';

  @override
  String get menuLanguageId => 'Bahasa Indonesia';

  @override
  String get menuLanguageEn => 'English';

  @override
  String get borrowerSectionTitle => 'Borrowers';

  @override
  String get searchHint => 'Search name/item/date...';

  @override
  String get statusSemua => 'All';

  @override
  String get statusDipinjam => 'Borrowed';

  @override
  String get statusDikembalikan => 'Returned';

  @override
  String get statusTerlambat => 'Overdue';

  @override
  String get sortTerbaru => 'Latest';

  @override
  String get sortTempoTerdekat => 'Nearest due date';

  @override
  String get sortTempoTerjauh => 'Farthest due date';

  @override
  String get sortNamaAZ => 'Name A-Z';

  @override
  String errorPrefix(Object message) {
    return 'Error: $message';
  }

  @override
  String get msgLoadFailed => 'Failed to load borrowing data.';

  @override
  String get msgAddFailed => 'Failed to add borrowing data.';

  @override
  String get msgEditFailed => 'Failed to update borrowing data.';

  @override
  String get msgStatusFailed => 'Failed to update borrowing status.';

  @override
  String get msgDeleteFailed => 'Failed to delete borrowing data.';

  @override
  String get msgNoWaCandidate => 'No WA reminder candidates right now.';

  @override
  String msgWaMassalDone(int count) {
    return 'WA reminder opened for $count borrowers.';
  }

  @override
  String get msgWaMassalFailed => 'Failed to run bulk WA reminder.';

  @override
  String msgBackupDone(Object path) {
    return 'Backup saved at: $path';
  }

  @override
  String get msgBackupFailed => 'Failed to create data backup.';

  @override
  String msgRestoreDone(int count) {
    return 'Restore successful: $count items loaded.';
  }

  @override
  String get msgRestoreFailed => 'Failed to restore backup data.';

  @override
  String msgCsvDone(Object path) {
    return 'CSV report saved at: $path';
  }

  @override
  String get msgCsvFailed => 'Failed to export CSV report.';

  @override
  String msgPdfDone(Object path) {
    return 'PDF report saved at: $path';
  }

  @override
  String get msgPdfFailed => 'Failed to export PDF report.';

  @override
  String get auditTitle => 'Audit Trail';

  @override
  String get auditEmpty => 'No activity logs yet.';

  @override
  String get close => 'Close';

  @override
  String get emptyBorrowTitle => 'No borrowing data yet';

  @override
  String get emptyBorrowDesc => 'Press + to add new data';

  @override
  String borrowDatePrefix(Object date) {
    return 'Borrowed: $date';
  }

  @override
  String returnDatePrefix(Object date) {
    return 'Return: $date';
  }

  @override
  String get returnDateNone => 'Return: -';

  @override
  String remainingTimePrefix(Object value) {
    return 'Remaining time: $value';
  }

  @override
  String get alreadyReturned => 'Already returned';

  @override
  String get invalidDateFormat => 'Invalid date format';

  @override
  String get dueToday => 'Due today';

  @override
  String daysRemaining(int count) {
    return '$count day(s) left';
  }

  @override
  String daysLate(int count) {
    return '$count day(s) overdue';
  }

  @override
  String get contact => 'Contact';

  @override
  String get edit => 'Edit';

  @override
  String get waNumberMissing => 'Borrower\'s WhatsApp number is empty.';

  @override
  String get waUnavailable => 'WhatsApp can\'t be opened on this device.';

  @override
  String get waOpenFailed => 'Failed to open WhatsApp.';
}
