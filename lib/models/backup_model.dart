class BackupManifest {
  final String appName;
  final int backupFormatVersion;
  final int databaseSchemaVersion;
  final String appVersion;
  final String createdAt;
  final Map<String, int> recordCounts;
  final String databaseSha256;
  final String settingsSha256;
  final bool isEncrypted;

  const BackupManifest({
    required this.appName,
    required this.backupFormatVersion,
    required this.databaseSchemaVersion,
    required this.appVersion,
    required this.createdAt,
    required this.recordCounts,
    required this.databaseSha256,
    required this.settingsSha256,
    this.isEncrypted = false,
  });

  Map<String, dynamic> toJson() => {
        'app_name': appName,
        'backup_format_version': backupFormatVersion,
        'database_schema_version': databaseSchemaVersion,
        'app_version': appVersion,
        'created_at': createdAt,
        'record_counts': recordCounts,
        'database_sha256': databaseSha256,
        'settings_sha256': settingsSha256,
        'is_encrypted': isEncrypted,
      };

  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    final countsRaw = json['record_counts'] as Map<String, dynamic>? ?? {};
    return BackupManifest(
      appName: json['app_name'] as String,
      backupFormatVersion: (json['backup_format_version'] as num).toInt(),
      databaseSchemaVersion: (json['database_schema_version'] as num).toInt(),
      appVersion: json['app_version'] as String,
      createdAt: json['created_at'] as String,
      recordCounts: countsRaw.map((k, v) => MapEntry(k, (v as num).toInt())),
      databaseSha256: json['database_sha256'] as String,
      settingsSha256: json['settings_sha256'] as String,
      isEncrypted: (json['is_encrypted'] as bool?) ?? false,
    );
  }
}

class BackupPreview {
  final BackupManifest manifest;
  final Map<String, dynamic> databaseJson;
  final Map<String, dynamic> settingsJson;
  final String fileName;

  const BackupPreview({
    required this.manifest,
    required this.databaseJson,
    required this.settingsJson,
    required this.fileName,
  });
}

class RestoreSummary {
  final bool isReplace;
  final Map<String, int> insertedCounts;
  final Map<String, int> skippedDuplicates;
  final String? safetyBackupPath;

  const RestoreSummary({
    required this.isReplace,
    required this.insertedCounts,
    required this.skippedDuplicates,
    this.safetyBackupPath,
  });
}

