import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'database_service.dart';

/// Internal fail-safe JSON backup & automatic crash-recovery service.
/// Stores atomic, SHA-256 verified JSON snapshots in the app's private directory
/// so data can be recovered automatically if the SQLite database is corrupted or lost.
class CrashRecoveryService {
  final DatabaseService databaseService;
  final String? customRecoveryDirPath;

  Timer? _debounceTimer;
  bool _isWriting = false;
  bool _pendingWrite = false;

  CrashRecoveryService({
    required this.databaseService,
    this.customRecoveryDirPath,
  });

  Future<Directory?> _getRecoveryDir() async {
    try {
      if (customRecoveryDirPath != null) {
        final dir = Directory(customRecoveryDirPath!);
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      }
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'recovery'));
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Schedules a debounced background snapshot so rapid UI edits don't block the main thread.
  void scheduleSnapshot() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(writeSnapshotNow());
    });
  }

  /// Writes an atomic, SHA-256-verified JSON snapshot immediately.
  Future<void> writeSnapshotNow() async {
    if (_isWriting) {
      _pendingWrite = true;
      return;
    }
    _isWriting = true;
    try {
      final tables = await databaseService.exportAllTables();
      final totalRecords = tables.values.fold<int>(0, (sum, list) => sum + list.length);
      final payloadJson = jsonEncode(tables);
      final payloadHash = sha256.convert(utf8.encode(payloadJson)).toString();

      final envelope = {
        'format': 'tractor_nanban_failsafe_v1',
        'created_at': DateTime.now().toIso8601String(),
        'total_records': totalRecords,
        'sha256': payloadHash,
        'tables': tables,
      };
      final encoded = jsonEncode(envelope);

      final dir = await _getRecoveryDir();
      if (dir == null) return;
      final mainFile = File(p.join(dir.path, 'internal_failsafe_snapshot.json'));
      final prevFile = File(p.join(dir.path, 'internal_failsafe_snapshot.prev.json'));
      final tmpFile = File(p.join(dir.path, 'internal_failsafe_snapshot.json.tmp'));

      await tmpFile.writeAsString(encoded, flush: true);
      if (await mainFile.exists()) {
        await mainFile.copy(prevFile.path);
      }
      await tmpFile.rename(mainFile.path);
    } catch (_) {
      // Fail-safe snapshot must never crash the app
    } finally {
      _isWriting = false;
      if (_pendingWrite) {
        _pendingWrite = false;
        unawaited(writeSnapshotNow());
      }
    }
  }

  /// Checks database integrity and automatically restores from the internal JSON snapshot
  /// if the database is corrupted or unexpectedly empty while a valid snapshot exists.
  /// Returns `true` if an automatic recovery was performed.
  Future<bool> verifyAndRecoverIfNeeded() async {
    bool needsRecovery = false;
    int dbRecordCount = 0;

    try {
      final healthy = await databaseService.checkIntegrity();
      if (!healthy) {
        needsRecovery = true;
      } else {
        final counts = await databaseService.getTableCounts();
        dbRecordCount = counts.values.fold<int>(0, (a, b) => a + b);
        if (dbRecordCount == 0) {
          // Only recover into an empty DB if a non-empty valid failsafe snapshot exists
          final snapshot = await _loadBestValidSnapshot();
          if (snapshot != null && snapshot.totalRecords > 0) {
            needsRecovery = true;
          }
        }
      }
    } catch (_) {
      needsRecovery = true;
    }

    if (!needsRecovery) return false;

    final snapshot = await _loadBestValidSnapshot();
    if (snapshot == null || snapshot.totalRecords == 0) {
      return false;
    }

    await databaseService.restoreReplace(snapshot.tables);
    return true;
  }

  /// Clears internal failsafe snapshots when the user explicitly chooses "Clear Application Data".
  Future<void> clearSnapshots() async {
    _debounceTimer?.cancel();
    try {
      final dir = await _getRecoveryDir();
      if (dir == null) return;
      for (final name in [
        'internal_failsafe_snapshot.json',
        'internal_failsafe_snapshot.prev.json',
        'internal_failsafe_snapshot.json.tmp',
      ]) {
        final f = File(p.join(dir.path, name));
        if (await f.exists()) await f.delete();
      }
    } catch (_) {
      // Ignore cleanup errors
    }
  }

  Future<({Map<String, dynamic> tables, int totalRecords})?> _loadBestValidSnapshot() async {
    final dir = await _getRecoveryDir();
    if (dir == null) return null;
    for (final name in [
      'internal_failsafe_snapshot.json',
      'internal_failsafe_snapshot.prev.json',
    ]) {
      final file = File(p.join(dir.path, name));
      if (!await file.exists()) continue;
      try {
        final raw = await file.readAsString();
        final envelope = jsonDecode(raw) as Map<String, dynamic>;
        if (envelope['format'] != 'tractor_nanban_failsafe_v1') continue;
        final tables = envelope['tables'] as Map<String, dynamic>?;
        final expectedSha = envelope['sha256'] as String?;
        if (tables == null || expectedSha == null) continue;

        final actualSha = sha256.convert(utf8.encode(jsonEncode(tables))).toString();
        if (actualSha != expectedSha) continue;

        final totalRecords = (envelope['total_records'] as num?)?.toInt() ?? 0;
        return (tables: tables, totalRecords: totalRecords);
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  void dispose() {
    _debounceTimer?.cancel();
  }
}
