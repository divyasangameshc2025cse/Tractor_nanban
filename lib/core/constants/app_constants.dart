class AppConstants {
  AppConstants._();

  static const String appName = 'Tractor Nanban';
  static const String appVersion = '1.2.5';
  static const int databaseVersion = 2;
  static const String databaseName = 'tractor_nanban.db';

  // Backup constants
  static const String backupExtension = '.tnbackup';
  static const int backupFormatVersion = 1;
  static const String backupRootFolder = 'TractorNanban_Backup';

  // Work types
  static const String workTypeImplement = 'implement';
  static const String workTypeTrailer = 'trailer';

  // Payment methods
  static const String paymentMethodCash = 'Cash';
  static const String paymentMethodUpi = 'UPI';

  // Settings keys
  static const String keyUse24Hour = 'use_24_hour';
  static const String keyDateFormat = 'date_format';
  static const String keyLastBackupDate = 'last_backup_date';
  static const String keyLastBackupFile = 'last_backup_file';
  static const String keyUpiId = 'gpay_upi_id';
  static const String keyUpiPayeeName = 'gpay_payee_name';
  static const String keyUpiRedirectUrl = 'upi_redirect_url';
  static const String defaultUpiRedirectUrl =
      'https://divyasangameshc2025cse.github.io/payment_gateway/';
  static const String keyLanguageCode = 'language_code';
  static const String keyProfileName = 'profile_name';
  static const String keyProfileCompanyName = 'profile_company_name';
  static const String keyProfileImagePath = 'profile_image_path';
  static const String keyShowProfileNameInPdf = 'show_profile_name_in_pdf';
  static const String keyShowProfileCompanyInPdf = 'show_profile_company_in_pdf';
  static const String keyShowProfilePhotoInPdf = 'show_profile_photo_in_pdf';
  static const String keyThemePreset = 'theme_preset';
}

