import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appName.
  ///
  /// In id, this message translates to:
  /// **'Barangku Dipinjam'**
  String get appName;

  /// No description provided for @dashboardTitle.
  ///
  /// In id, this message translates to:
  /// **'Dashboard'**
  String get dashboardTitle;

  /// No description provided for @menuQuickTitle.
  ///
  /// In id, this message translates to:
  /// **'Menu Cepat'**
  String get menuQuickTitle;

  /// No description provided for @menuQuickDesc.
  ///
  /// In id, this message translates to:
  /// **'Akses fitur penting dari panel samping.'**
  String get menuQuickDesc;

  /// No description provided for @menuWaMassal.
  ///
  /// In id, this message translates to:
  /// **'WA Massal'**
  String get menuWaMassal;

  /// No description provided for @menuBackupJson.
  ///
  /// In id, this message translates to:
  /// **'Backup JSON'**
  String get menuBackupJson;

  /// No description provided for @menuRestoreJson.
  ///
  /// In id, this message translates to:
  /// **'Restore JSON'**
  String get menuRestoreJson;

  /// No description provided for @menuExportCsv.
  ///
  /// In id, this message translates to:
  /// **'Export CSV Bulan Ini'**
  String get menuExportCsv;

  /// No description provided for @menuExportPdf.
  ///
  /// In id, this message translates to:
  /// **'Export PDF Bulan Ini'**
  String get menuExportPdf;

  /// No description provided for @menuAuditTrail.
  ///
  /// In id, this message translates to:
  /// **'Lihat Audit Trail'**
  String get menuAuditTrail;

  /// No description provided for @menuLanguageTitle.
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get menuLanguageTitle;

  /// No description provided for @menuLanguageSystem.
  ///
  /// In id, this message translates to:
  /// **'Ikuti Sistem'**
  String get menuLanguageSystem;

  /// No description provided for @menuLanguageId.
  ///
  /// In id, this message translates to:
  /// **'Bahasa Indonesia'**
  String get menuLanguageId;

  /// No description provided for @menuLanguageEn.
  ///
  /// In id, this message translates to:
  /// **'English'**
  String get menuLanguageEn;

  /// No description provided for @borrowerSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Peminjam'**
  String get borrowerSectionTitle;

  /// No description provided for @searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari nama/barang/tanggal...'**
  String get searchHint;

  /// No description provided for @statusSemua.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get statusSemua;

  /// No description provided for @statusDipinjam.
  ///
  /// In id, this message translates to:
  /// **'Dipinjam'**
  String get statusDipinjam;

  /// No description provided for @statusDikembalikan.
  ///
  /// In id, this message translates to:
  /// **'Dikembalikan'**
  String get statusDikembalikan;

  /// No description provided for @statusTerlambat.
  ///
  /// In id, this message translates to:
  /// **'Terlambat'**
  String get statusTerlambat;

  /// No description provided for @sortTerbaru.
  ///
  /// In id, this message translates to:
  /// **'Terbaru'**
  String get sortTerbaru;

  /// No description provided for @sortTempoTerdekat.
  ///
  /// In id, this message translates to:
  /// **'Tempo terdekat'**
  String get sortTempoTerdekat;

  /// No description provided for @sortTempoTerjauh.
  ///
  /// In id, this message translates to:
  /// **'Tempo terjauh'**
  String get sortTempoTerjauh;

  /// No description provided for @sortNamaAZ.
  ///
  /// In id, this message translates to:
  /// **'Nama A-Z'**
  String get sortNamaAZ;

  /// No description provided for @errorPrefix.
  ///
  /// In id, this message translates to:
  /// **'Error: {message}'**
  String errorPrefix(Object message);

  /// No description provided for @msgLoadFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat data peminjaman.'**
  String get msgLoadFailed;

  /// No description provided for @msgAddFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal menambah data peminjaman.'**
  String get msgAddFailed;

  /// No description provided for @msgEditFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memperbarui data peminjaman.'**
  String get msgEditFailed;

  /// No description provided for @msgStatusFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memperbarui status peminjaman.'**
  String get msgStatusFailed;

  /// No description provided for @msgDeleteFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal menghapus data peminjaman.'**
  String get msgDeleteFailed;

  /// No description provided for @msgNoWaCandidate.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kandidat reminder WA saat ini.'**
  String get msgNoWaCandidate;

  /// No description provided for @msgWaMassalDone.
  ///
  /// In id, this message translates to:
  /// **'Reminder WA dibuka untuk {count} peminjam.'**
  String msgWaMassalDone(int count);

  /// No description provided for @msgWaMassalFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal menjalankan reminder WA massal.'**
  String get msgWaMassalFailed;

  /// No description provided for @msgBackupDone.
  ///
  /// In id, this message translates to:
  /// **'Backup tersimpan di: {path}'**
  String msgBackupDone(Object path);

  /// No description provided for @msgBackupFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membuat backup data.'**
  String get msgBackupFailed;

  /// No description provided for @msgRestoreDone.
  ///
  /// In id, this message translates to:
  /// **'Restore berhasil: {count} data dimuat.'**
  String msgRestoreDone(int count);

  /// No description provided for @msgRestoreFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal restore data backup.'**
  String get msgRestoreFailed;

  /// No description provided for @msgCsvDone.
  ///
  /// In id, this message translates to:
  /// **'Laporan CSV tersimpan di: {path}'**
  String msgCsvDone(Object path);

  /// No description provided for @msgCsvFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal export laporan CSV.'**
  String get msgCsvFailed;

  /// No description provided for @msgPdfDone.
  ///
  /// In id, this message translates to:
  /// **'Laporan PDF tersimpan di: {path}'**
  String msgPdfDone(Object path);

  /// No description provided for @msgPdfFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal export laporan PDF.'**
  String get msgPdfFailed;

  /// No description provided for @auditTitle.
  ///
  /// In id, this message translates to:
  /// **'Audit Trail'**
  String get auditTitle;

  /// No description provided for @auditEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada log aktivitas.'**
  String get auditEmpty;

  /// No description provided for @close.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get close;

  /// No description provided for @emptyBorrowTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data peminjaman'**
  String get emptyBorrowTitle;

  /// No description provided for @emptyBorrowDesc.
  ///
  /// In id, this message translates to:
  /// **'Tekan tombol + untuk menambahkan data baru'**
  String get emptyBorrowDesc;

  /// No description provided for @borrowDatePrefix.
  ///
  /// In id, this message translates to:
  /// **'Pinjam: {date}'**
  String borrowDatePrefix(Object date);

  /// No description provided for @returnDatePrefix.
  ///
  /// In id, this message translates to:
  /// **'Kembalikan: {date}'**
  String returnDatePrefix(Object date);

  /// No description provided for @returnDateNone.
  ///
  /// In id, this message translates to:
  /// **'Kembalikan: -'**
  String get returnDateNone;

  /// No description provided for @remainingTimePrefix.
  ///
  /// In id, this message translates to:
  /// **'Sisa waktu: {value}'**
  String remainingTimePrefix(Object value);

  /// No description provided for @alreadyReturned.
  ///
  /// In id, this message translates to:
  /// **'Sudah dikembalikan'**
  String get alreadyReturned;

  /// No description provided for @invalidDateFormat.
  ///
  /// In id, this message translates to:
  /// **'Format tanggal tidak valid'**
  String get invalidDateFormat;

  /// No description provided for @dueToday.
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo hari ini'**
  String get dueToday;

  /// No description provided for @daysRemaining.
  ///
  /// In id, this message translates to:
  /// **'{count} hari lagi'**
  String daysRemaining(int count);

  /// No description provided for @daysLate.
  ///
  /// In id, this message translates to:
  /// **'Terlambat {count} hari'**
  String daysLate(int count);

  /// No description provided for @contact.
  ///
  /// In id, this message translates to:
  /// **'Hubungi'**
  String get contact;

  /// No description provided for @edit.
  ///
  /// In id, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @waNumberMissing.
  ///
  /// In id, this message translates to:
  /// **'Nomor WhatsApp peminjam belum diisi.'**
  String get waNumberMissing;

  /// No description provided for @waUnavailable.
  ///
  /// In id, this message translates to:
  /// **'WhatsApp tidak dapat dibuka di perangkat ini.'**
  String get waUnavailable;

  /// No description provided for @waOpenFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membuka WhatsApp.'**
  String get waOpenFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
