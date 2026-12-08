import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' hide Hmac;
import 'package:cryptography/cryptography.dart';

import '../core/constants/app_constants.dart';
import '../models/backup_model.dart';
import 'backup_service.dart';
import 'database_service.dart';
import 'settings_service.dart';

class BackupValidationException implements Exception {
  final String message;
  const BackupValidationException(this.message);

  @override
  String toString() => message;
}

class RestoreService {
  final DatabaseService databaseService;
  final SettingsService settingsService;
  final BackupService backupService;

  RestoreService({
    required this.databaseService,
    required this.settingsService,
    required this.backupService,
  });

  /// Checks if the archive manifest indicates password encryption without needing the password first.
  BackupManifest inspectManifest(Uint8List zipBytes) {
    final archive = _decodeZip(zipBytes);
    final manifestFile = _findFile(archive, 'manifest.json');
    if (manifestFile == null) {
      throw const BackupValidationException(
        'Invalid backup: manifest.json is missing.',
      );
    }
    try {
      final jsonMap = jsonDecode(
        utf8.decode(manifestFile.content as List<int>),
      ) as Map<String, dynamic>;
      final manifest = BackupManifest.fromJson(jsonMap);
      _validateManifest(manifest);
      return manifest;
    } on BackupValidationException {
      rethrow;
    } catch (_) {
      throw const BackupValidationException(
        'Invalid or corrupted manifest.json.',
      );
    }
  }

  /// Validates the `.tnbackup` file structure, version, checksums, and relationships.
  Future<BackupPreview> validateAndParseBackup({
    required Uint8List zipBytes,
    required String fileName,
    String? password,
  }) async {
    if (!fileName.toLowerCase().endsWith(AppConstants.backupExtension)) {
      throw const BackupValidationException(
        'Unsupported file type. Please select a .tnbackup file.',
      );
    }

    final archive = _decodeZip(zipBytes);
    final manifest = inspectManifest(zipBytes);

    Uint8List dbBytes;
    Uint8List settingsBytes;

    if (manifest.isEncrypted) {
      if (password == null || password.isEmpty) {
        throw const BackupValidationException(
          'This backup is password-protected. Please enter the password.',
        );
      }
      final encDbFile = _findFile(archive, 'database.json.enc');
      final encSettingsFile = _findFile(archive, 'settings.json.enc');
      if (encDbFile == null || encSettingsFile == null) {
        throw const BackupValidationException(
          'Encrypted backup payload is incomplete.',
        );
      }
      dbBytes = await _decryptBytes(
        Uint8List.fromList(encDbFile.content as List<int>),
        password,
      );
      settingsBytes = await _decryptBytes(
        Uint8List.fromList(encSettingsFile.content as List<int>),
        password,
      );
    } else {
      final dbFile = _findFile(archive, 'database.json');
      final settingsFile = _findFile(archive, 'settings.json');
      if (dbFile == null || settingsFile == null) {
        throw const BackupValidationException(
          'Backup is missing database.json or settings.json.',
        );
      }
      dbBytes = Uint8List.fromList(dbFile.content as List<int>);
      settingsBytes = Uint8List.fromList(settingsFile.content as List<int>);
    }

    // Verify SHA-256 integrity checksums
    final actualDbHash = sha256.convert(dbBytes).toString();
    if (actualDbHash != manifest.databaseSha256) {
      throw const BackupValidationException(
        'Database integrity check failed (SHA-256 mismatch). File may be corrupted.',
      );
    }
    final actualSettingsHash = sha256.convert(settingsBytes).toString();
    if (actualSettingsHash != manifest.settingsSha256) {
      throw const BackupValidationException(
        'Settings integrity check failed (SHA-256 mismatch). File may be corrupted.',
      );
    }

    final Map<String, dynamic> dbJson;
    final Map<String, dynamic> settingsJson;
    try {
      dbJson = jsonDecode(utf8.decode(dbBytes)) as Map<String, dynamic>;
      settingsJson =
          jsonDecode(utf8.decode(settingsBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const BackupValidationException('Backup JSON data is corrupted.');
    }

    _validateDatabaseStructureAndRelations(dbJson);

    return BackupPreview(
      manifest: manifest,
      databaseJson: dbJson,
      settingsJson: settingsJson,
      fileName: fileName,
    );
  }

  Future<RestoreSummary> restoreReplace(
    BackupPreview preview, {
    bool createSafetyBackup = true,
  }) async {
    String? safetyPath;
    if (createSafetyBackup) {
      safetyPath = await backupService.createSafetyBackupFile();
    }

    final inserted = await databaseService.restoreReplace(preview.databaseJson);
    await settingsService.importSettings(preview.settingsJson);

    return RestoreSummary(
      isReplace: true,
      insertedCounts: inserted,
      skippedDuplicates: const {},
      safetyBackupPath: safetyPath,
    );
  }

  Future<RestoreSummary> restoreMerge(BackupPreview preview) async {
    final result = await databaseService.restoreMerge(preview.databaseJson);
    return RestoreSummary(
      isReplace: false,
      insertedCounts: result.inserted,
      skippedDuplicates: result.skipped,
    );
  }

  Archive _decodeZip(Uint8List bytes) {
    try {
      return ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const BackupValidationException(
        'Unable to read backup archive. File may be corrupted.',
      );
    }
  }

  ArchiveFile? _findFile(Archive archive, String targetName) {
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name == targetName ||
          file.name == '${AppConstants.backupRootFolder}/$targetName' ||
          file.name.endsWith('/$targetName')) {
        return file;
      }
    }
    return null;
  }

  void _validateManifest(BackupManifest manifest) {
    if (manifest.appName != AppConstants.appName) {
      throw const BackupValidationException(
        'This file is not a Tractor Nanban backup.',
      );
    }
    if (manifest.backupFormatVersion > AppConstants.backupFormatVersion) {
      throw const BackupValidationException(
        'Backup format version is newer than this app supports. Please update Tractor Nanban.',
      );
    }
    if (manifest.databaseSchemaVersion > AppConstants.databaseVersion) {
      throw const BackupValidationException(
        'Database schema version is newer than this app supports. Please update Tractor Nanban.',
      );
    }
  }

  void _validateDatabaseStructureAndRelations(Map<String, dynamic> dbJson) {
    const requiredTables = [
      'implements',
      'parties',
      'work_entries',
      'invoices',
      'invoice_items',
      'payments',
    ];
    for (final table in requiredTables) {
      if (!dbJson.containsKey(table) || dbJson[table] is! List) {
        throw BackupValidationException(
          'Backup is missing required table "$table".',
        );
      }
    }

    final partyIds = (dbJson['parties'] as List)
        .map((e) => (e as Map<String, dynamic>)['id'] as String)
        .toSet();
    final invoiceIds = (dbJson['invoices'] as List)
        .map((e) => (e as Map<String, dynamic>)['id'] as String)
        .toSet();
    final workIds = (dbJson['work_entries'] as List)
        .map((e) => (e as Map<String, dynamic>)['id'] as String)
        .toSet();

    for (final raw in dbJson['work_entries'] as List) {
      final w = raw as Map<String, dynamic>;
      if (!partyIds.contains(w['party_id'])) {
        throw const BackupValidationException(
          'Backup contains work entry with missing party reference.',
        );
      }
    }
    for (final raw in dbJson['invoices'] as List) {
      final inv = raw as Map<String, dynamic>;
      if (!partyIds.contains(inv['party_id'])) {
        throw const BackupValidationException(
          'Backup contains invoice with missing party reference.',
        );
      }
    }
    for (final raw in dbJson['invoice_items'] as List) {
      final item = raw as Map<String, dynamic>;
      if (!invoiceIds.contains(item['invoice_id']) ||
          !workIds.contains(item['work_entry_id'])) {
        throw const BackupValidationException(
          'Backup contains invoice item with broken reference.',
        );
      }
    }
    for (final raw in dbJson['payments'] as List) {
      final pay = raw as Map<String, dynamic>;
      if (!invoiceIds.contains(pay['invoice_id']) ||
          !partyIds.contains(pay['party_id'])) {
        throw const BackupValidationException(
          'Backup contains payment with broken reference.',
        );
      }
    }
  }

  Future<Uint8List> _decryptBytes(
    Uint8List encryptedJsonBytes,
    String password,
  ) async {
    try {
      final envelope =
          jsonDecode(utf8.decode(encryptedJsonBytes)) as Map<String, dynamic>;
      final salt = base64Decode(envelope['salt'] as String);
      final nonce = base64Decode(envelope['nonce'] as String);
      final macBytes = base64Decode(envelope['mac'] as String);
      final cipherText = base64Decode(envelope['ciphertext'] as String);
      final iterations = (envelope['iterations'] as num?)?.toInt() ?? 100000;

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );
      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );

      final algorithm = AesGcm.with256bits();
      final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
      final plain = await algorithm.decrypt(secretBox, secretKey: secretKey);
      return Uint8List.fromList(plain);
    } catch (_) {
      throw const BackupValidationException(
        'Incorrect password or corrupted encrypted backup.',
      );
    }
  }
}
