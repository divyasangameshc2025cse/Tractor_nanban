import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/backup_model.dart';
import '../../providers/app_provider.dart';
import '../../services/restore_service.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_app_bar.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _isBusy = false;

  Future<void> _exportBackup() async {
    final password = await _askOptionalEncryptionPassword();
    if (password == null && !mounted) return;
    // Note: empty string means no encryption; null means user cancelled dialog.
    if (password == null) return;

    setState(() => _isBusy = true);
    try {
      final provider = context.read<AppProvider>();
      final result = await provider.backupService.createBackupBytes(
        password: password.isEmpty ? null : password,
      );

      if (!mounted) return;
      final action = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Backup Ready: ${result.fileName}',
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Size: ${(result.bytes.length / 1024).toStringAsFixed(1)} KB'
                  '${result.manifest.isEncrypted ? ' • AES-256 Encrypted' : ''}',
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('save'),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: const Text('Save to Device Storage'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop('share'),
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('Share (WhatsApp / Quick Share / Drive)'),
                ),
              ],
            ),
          ),
        ),
      );

      if (action == 'save') {
        final savedUri = await FilePicker.saveFile(
          dialogTitle: 'Save Tractor Nanban Backup',
          fileName: result.fileName,
          bytes: result.bytes,
        );
        if (savedUri != null) {
          await provider.updateLastBackupInfo(DateTime.now().toIso8601String(), result.fileName);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Backup saved: ${result.fileName}'),
                backgroundColor: AppColors.primaryGreen,
              ),
            );
          }
        }
      } else if (action == 'share') {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File(p.join(tempDir.path, result.fileName));
        await tempFile.writeAsBytes(result.bytes, flush: true);

        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(tempFile.path)],
            text: 'Tractor Nanban Full Backup (${result.fileName})',
          ),
        );
        await provider.updateLastBackupInfo(DateTime.now().toIso8601String(), result.fileName);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Backup exported: ${result.fileName}'),
              backgroundColor: AppColors.primaryGreen,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e'), backgroundColor: AppColors.pendingRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// Returns `null` if cancelled, `''` for unencrypted, or the chosen password.
  Future<String?> _askOptionalEncryptionPassword() async {
    bool usePassword = false;
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Export Full Backup', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Creates a portable .tnbackup archive containing all parties, implements, work history, invoices, payments, and settings.',
                  style: TextStyle(fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Protect with Password', style: TextStyle(fontSize: 14.5)),
                  subtitle: const Text('Optional AES-256-GCM encryption', style: TextStyle(fontSize: 12)),
                  value: usePassword,
                  activeTrackColor: AppColors.primaryGreen,
                  onChanged: (v) => setDialogState(() => usePassword = v),
                ),
                if (usePassword) ...[
                  TextFormField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Backup Password'),
                    validator: (v) =>
                        (v == null || v.length < 4) ? 'Minimum 4 characters' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirm Password'),
                    validator: (v) => v != passCtrl.text ? 'Passwords do not match' : null,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                FocusScope.of(ctx).unfocus();
                Navigator.of(ctx).pop(null);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!usePassword) {
                  FocusScope.of(ctx).unfocus();
                  Navigator.of(ctx).pop('');
                } else if (formKey.currentState!.validate()) {
                  FocusScope.of(ctx).unfocus();
                  Navigator.of(ctx).pop(passCtrl.text);
                }
              },
              child: const Text('Create Backup'),
            ),
          ],
        ),
      ),
    );

    Future<void>.delayed(const Duration(milliseconds: 350), () {
      passCtrl.dispose();
      confirmCtrl.dispose();
    });
    return res;
  }

  Future<void> _importBackup() async {
    setState(() => _isBusy = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.any,
      );
      if (picked.isEmpty) return;

      final file = picked.first;
      final fileName = file.name;
      final bytes = await file.readAsBytes();

      if (!mounted) return;
      final provider = context.read<AppProvider>();
      final manifest = provider.restoreService.inspectManifest(bytes);

      String? password;
      if (manifest.isEncrypted) {
        password = await _askDecryptPassword();
        if (password == null) return;
      }

      final preview = await provider.restoreService.validateAndParseBackup(
        zipBytes: bytes,
        fileName: fileName,
        password: password,
      );

      if (!mounted) return;
      await _showRestoreOptionsDialog(preview);
    } on BackupValidationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.pendingRed),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: AppColors.pendingRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<String?> _askDecryptPassword() async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Encrypted Backup', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter the password used to encrypt this .tnbackup file.'),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.of(ctx).pop(null);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.of(ctx).pop(ctrl.text);
            },
            child: const Text('Unlock'),
          ),
        ],
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      ctrl.dispose();
    });
    return res;
  }

  Future<void> _showRestoreOptionsDialog(BackupPreview preview) async {
    final counts = preview.manifest.recordCounts;
    final created = DateTime.tryParse(preview.manifest.createdAt) ?? DateTime.now();

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Backup Verified', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${preview.fileName}', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('Created: ${Formatters.formatDateTime(created)}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
            const Divider(height: 16),
            _countLine('Parties', counts['parties'] ?? 0),
            _countLine('Implements', counts['implements'] ?? 0),
            _countLine('Work Records', counts['work_entries'] ?? 0),
            _countLine('Invoices', counts['invoices'] ?? 0),
            _countLine('Payments', counts['payments'] ?? 0),
            const Divider(height: 16),
            const Text(
              'Choose how to restore:',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('merge'),
            child: const Text('Merge Data'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.pendingRed),
            onPressed: () => Navigator.of(ctx).pop('replace'),
            child: const Text('Replace Existing'),
          ),
        ],
      ),
    );

    if (choice == null || !mounted) return;

    final provider = context.read<AppProvider>();
    if (choice == 'replace') {
      final confirmed = await showConfirmationDialog(
        context,
        title: 'Replace Existing Data?',
        message:
            'A safety backup of your current device data will be created automatically first. Then all current records will be replaced by the imported backup.',
        confirmLabel: 'Replace & Restore',
        isDestructive: true,
      );
      if (!confirmed || !mounted) return;

      final summary = await provider.restoreService.restoreReplace(preview);
      await provider.addNotification(
        title: 'Backup Restored (Replace)',
        message: 'Restored ${preview.fileName} cleanly.',
        category: 'backup',
      );
      await provider.refreshAll();
      if (mounted) _showRestoreSummaryDialog(summary);
    } else if (choice == 'merge') {
      final summary = await provider.restoreService.restoreMerge(preview);
      await provider.addNotification(
        title: 'Backup Restored (Merge)',
        message: 'Merged records from ${preview.fileName}.',
        category: 'backup',
      );
      await provider.refreshAll();
      if (mounted) _showRestoreSummaryDialog(summary);
    }
  }

  Future<void> _showRestoreSummaryDialog(RestoreSummary summary) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          summary.isReplace ? 'Restore Complete' : 'Merge Complete',
          style: const TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _countLine('Parties added', summary.insertedCounts['parties'] ?? 0),
            _countLine('Implements added', summary.insertedCounts['implements'] ?? 0),
            _countLine('Works added', summary.insertedCounts['work_entries'] ?? 0),
            _countLine('Invoices added', summary.insertedCounts['invoices'] ?? 0),
            _countLine('Payments added', summary.insertedCounts['payments'] ?? 0),
            if (!summary.isReplace) ...[
              const Divider(height: 14),
              Text(
                'Duplicates skipped: '
                '${summary.skippedDuplicates.values.fold<int>(0, (a, b) => a + b)}',
                style: const TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _countLine(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5)),
          Text('$count', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final lastDate = provider.lastBackupDate != null
              ? Formatters.formatDateTime(
                  DateTime.tryParse(provider.lastBackupDate!) ?? DateTime.now(),
                  use24Hour: provider.use24Hour,
                )
              : 'Never';

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Backup & Restore',
                      style: TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Transfer all Tractor Nanban data offline between Android phones using portable .tnbackup files.',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 13.5),
                    ),
                    const SizedBox(height: 16),

                    // Backup Info Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Backup Information',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: AppColors.darkGreen,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _infoRow('Last Backup Date', lastDate),
                          _infoRow('Backup File', provider.lastBackupFile ?? 'None'),
                          const Divider(height: 16),
                          _infoRow('Total Parties', '${provider.parties.length}'),
                          _infoRow('Total Implements', '${provider.implementsList.length}'),
                          _infoRow('Total Work Records', '${provider.workEntries.length}'),
                          _infoRow('Total Invoices', '${provider.invoices.length}'),
                          _infoRow('Total Payments', '${provider.payments.length}'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Export Full Backup Button
                    ElevatedButton.icon(
                      onPressed: _isBusy ? null : _exportBackup,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text('Export Full Backup'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Import & Restore Backup Button
                    OutlinedButton.icon(
                      onPressed: _isBusy ? null : _importBackup,
                      icon: const Icon(Icons.restore_page_outlined, color: AppColors.primaryGreen),
                      label: const Text(
                        'Import & Restore Backup',
                        style: TextStyle(color: AppColors.primaryGreen),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isBusy)
                Container(
                  color: Colors.black26,
                  child: const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: AppColors.primaryGreen),
                            SizedBox(height: 12),
                            Text('Processing backup...'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13.5, color: AppColors.primaryText)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
