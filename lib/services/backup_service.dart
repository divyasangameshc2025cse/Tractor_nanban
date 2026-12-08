import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' hide Hmac;
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/constants/app_constants.dart';
import '../models/backup_model.dart';
import 'database_service.dart';
import 'settings_service.dart';

class BackupResult {
  final Uint8List bytes;
  final String fileName;
  final BackupManifest manifest;

  const BackupResult({
    required this.bytes,
    required this.fileName,
    required this.manifest,
  });
}

class BackupService {
  final DatabaseService databaseService;
  final SettingsService settingsService;

  BackupService({
    required this.databaseService,
    required this.settingsService,
  });

  String buildDefaultFileName([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    return 'TractorNanban_Backup_$dd-$mm-$yyyy${AppConstants.backupExtension}';
  }

  /// Creates an in-memory `.tnbackup` ZIP archive containing manifest, database snapshot,
  /// settings, and SHA-256 integrity checksums. Optionally encrypts database & settings
  /// using AES-256-GCM with PBKDF2-HMAC-SHA256 derived key and random salt/nonce.
  Future<BackupResult> createBackupBytes({String? password}) async {
    final tables = await databaseService.exportAllTables();
    final settings = await settingsService.exportSettings();

    final dbJsonString = jsonEncode(tables);
    final settingsJsonString = jsonEncode(settings);

    final dbPlainBytes = Uint8List.fromList(utf8.encode(dbJsonString));
    final settingsPlainBytes = Uint8List.fromList(utf8.encode(settingsJsonString));

    final dbSha256 = sha256.convert(dbPlainBytes).toString();
    final settingsSha256 = sha256.convert(settingsPlainBytes).toString();

    final counts = <String, int>{
      for (final entry in tables.entries) entry.key: entry.value.length,
    };

    final isEncrypted = password != null && password.isNotEmpty;
    final nowIso = DateTime.now().toIso8601String();
    final manifest = BackupManifest(
      appName: AppConstants.appName,
      backupFormatVersion: AppConstants.backupFormatVersion,
      databaseSchemaVersion: AppConstants.databaseVersion,
      appVersion: AppConstants.appVersion,
      createdAt: nowIso,
      recordCounts: counts,
      databaseSha256: dbSha256,
      settingsSha256: settingsSha256,
      isEncrypted: isEncrypted,
    );

    final manifestBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest.toJson()));

    final archive = Archive();
    const root = AppConstants.backupRootFolder;
    archive.addFile(ArchiveFile('$root/manifest.json', manifestBytes.length, manifestBytes));

    if (isEncrypted) {
      final encryptedDb = await _encryptBytes(dbPlainBytes, password);
      final encryptedSettings = await _encryptBytes(settingsPlainBytes, password);
      archive.addFile(ArchiveFile('$root/database.json.enc', encryptedDb.length, encryptedDb));
      archive.addFile(
        ArchiveFile('$root/settings.json.enc', encryptedSettings.length, encryptedSettings),
      );
    } else {
      archive.addFile(ArchiveFile('$root/database.json', dbPlainBytes.length, dbPlainBytes));
      archive.addFile(
        ArchiveFile('$root/settings.json', settingsPlainBytes.length, settingsPlainBytes),
      );
    }

    // Reserve attachments directory in archive structure
    archive.addFile(ArchiveFile('$root/attachments/.keep', 0, Uint8List(0)));

    final encodedZip = ZipEncoder().encode(archive);
    final zipBytes = Uint8List.fromList(encodedZip);
    final fileName = buildDefaultFileName();

    return BackupResult(bytes: zipBytes, fileName: fileName, manifest: manifest);
  }

  /// Writes a safety backup to the app's local documents directory before destructive actions.
  Future<String> createSafetyBackupFile() async {
    final result = await createBackupBytes();
    final dir = await getApplicationDocumentsDirectory();
    final safetyDir = Directory(p.join(dir.path, 'safety_backups'));
    if (!await safetyDir.exists()) {
      await safetyDir.create(recursive: true);
    }
    final ts = DateTime.now().millisecondsSinceEpoch;
    final filePath = p.join(safetyDir.path, 'SafetyBackup_$ts${AppConstants.backupExtension}');
    await File(filePath).writeAsBytes(result.bytes, flush: true);
    return filePath;
  }

  Future<Uint8List> _encryptBytes(Uint8List plainBytes, String password) async {
    final random = Random.secure();
    final salt = Uint8List.fromList(List<int>.generate(16, (_) => random.nextInt(256)));
    final nonce = Uint8List.fromList(List<int>.generate(12, (_) => random.nextInt(256)));

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );

    final algorithm = AesGcm.with256bits();
    final secretBox = await algorithm.encrypt(
      plainBytes,
      secretKey: secretKey,
      nonce: nonce,
    );

    final envelope = {
      'kdf': 'pbkdf2-sha256',
      'iterations': 100000,
      'cipher': 'aes-256-gcm',
      'salt': base64Encode(salt),
      'nonce': base64Encode(secretBox.nonce),
      'mac': base64Encode(secretBox.mac.bytes),
      'ciphertext': base64Encode(secretBox.cipherText),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }
}
