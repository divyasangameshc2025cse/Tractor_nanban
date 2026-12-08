import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/app_provider.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_app_bar.dart';
import '../backup_restore/backup_restore_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showGpayUpiDialog(BuildContext context, AppProvider provider) async {
    final upiCtrl = TextEditingController(text: provider.gpayUpiId);
    final nameCtrl = TextEditingController(text: provider.gpayPayeeName);
    final redirectCtrl = TextEditingController(text: provider.upiRedirectUrl);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('GPay / UPI Settings', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: upiCtrl,
                decoration: const InputDecoration(
                  labelText: 'GPay / UPI ID',
                  hintText: 'e.g. name@okaxis',
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isNotEmpty && !text.contains('@')) {
                    return 'Enter a valid UPI ID (e.g. user@okicici)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Payee Name',
                  hintText: 'Tractor Nanban',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: redirectCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'PDF Link Redirect URL (Optional)',
                  hintText: 'https://yoursite.com/pay.html',
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isNotEmpty &&
                      !text.startsWith('https://') &&
                      !text.startsWith('http://')) {
                    return 'Must start with https:// or http://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'QR always works offline. Setting an https:// redirect URL makes the PDF hyperlink clickable in Google Drive & Mi PDF Viewer.',
                style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await provider.setGpaySettings(
        upiId: upiCtrl.text,
        payeeName: nameCtrl.text,
        redirectUrl: redirectCtrl.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('GPay UPI settings saved'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    }
    upiCtrl.dispose();
    nameCtrl.dispose();
    redirectCtrl.dispose();
  }

  Future<void> _showProfileDialog(BuildContext context, AppProvider provider) async {
    final nameCtrl = TextEditingController(text: provider.profileName);
    final companyCtrl = TextEditingController(text: provider.profileCompanyName);
    String currentPhotoPath = provider.profileImagePath;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Profile Details', style: TextStyle(fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picked = await FilePicker.pickFiles(type: FileType.image);
                    if (picked.isEmpty) return;
                    final bytes = await picked.first.readAsBytes();
                    final dir = await getApplicationDocumentsDirectory();
                    final dest = File(p.join(dir.path, 'profile_photo.png'));
                    await dest.writeAsBytes(bytes, flush: true);
                    setDialogState(() => currentPhotoPath = dest.path);
                  },
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.lightGreen,
                    backgroundImage: (currentPhotoPath.isNotEmpty && File(currentPhotoPath).existsSync())
                        ? FileImage(File(currentPhotoPath))
                        : null,
                    child: (currentPhotoPath.isEmpty || !File(currentPhotoPath).existsSync())
                        ? const Icon(Icons.add_a_photo, color: AppColors.primaryGreen, size: 28)
                        : null,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () async {
                        final picked = await FilePicker.pickFiles(type: FileType.image);
                        if (picked.isEmpty) return;
                        final bytes = await picked.first.readAsBytes();
                        final dir = await getApplicationDocumentsDirectory();
                        final dest = File(p.join(dir.path, 'profile_photo.png'));
                        await dest.writeAsBytes(bytes, flush: true);
                        setDialogState(() => currentPhotoPath = dest.path);
                      },
                      child: const Text('Choose Photo'),
                    ),
                    if (currentPhotoPath.isNotEmpty)
                      TextButton(
                        onPressed: () => setDialogState(() => currentPhotoPath = ''),
                        child: const Text('Remove', style: TextStyle(color: AppColors.pendingRed)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Your Name (Optional)',
                    hintText: 'e.g. Murugan',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: companyCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Company / Business Name (Optional)',
                    hintText: 'e.g. Sri Murugan Agro Works',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await provider.setProfileDetails(
        name: nameCtrl.text,
        companyName: companyCtrl.text,
        imagePath: currentPhotoPath,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile details saved'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    }
    nameCtrl.dispose();
    companyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                s.settingsTitle,
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),

              // Preferences Card
              _SectionCard(
                title: 'Display & Formatting',
                children: [
                  const ListTile(
                    leading: Icon(Icons.currency_rupee, color: AppColors.primaryGreen),
                    title: Text('Currency'),
                    trailing: Text('INR (₹)', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_today, color: AppColors.primaryGreen),
                    title: const Text('Date Format'),
                    trailing: DropdownButton<String>(
                      value: provider.dateFormat,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'dd/MM/yyyy', child: Text('DD/MM/YYYY')),
                        DropdownMenuItem(value: 'dd-MM-yyyy', child: Text('DD-MM-YYYY')),
                        DropdownMenuItem(value: 'yyyy-MM-dd', child: Text('YYYY-MM-DD')),
                      ],
                      onChanged: (val) {
                        if (val != null) provider.setDateFormat(val);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.access_time, color: AppColors.primaryGreen),
                    title: const Text('24-Hour Time Format'),
                    subtitle: Text(provider.use24Hour ? 'e.g. 14:30' : 'e.g. 02:30 PM'),
                    value: provider.use24Hour,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: provider.setUse24Hour,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.translate_rounded, color: AppColors.primaryGreen),
                    title: Text(s.language),
                    trailing: DropdownButton<String>(
                      value: provider.languageCode,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('English')),
                        DropdownMenuItem(value: 'ta', child: Text('தமிழ் (Tamil)')),
                      ],
                      onChanged: (val) {
                        if (val != null) provider.setLanguageCode(val);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.qr_code_2_rounded, color: AppColors.primaryGreen),
                    title: Text(s.gpayUpiId),
                    subtitle: Text(
                      provider.gpayUpiId.isEmpty
                          ? 'Tap to set UPI ID for invoice QR'
                          : '${provider.gpayUpiId} (${provider.gpayPayeeName})',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showGpayUpiDialog(context, provider),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Profile & Invoice Header Card
              _SectionCard(
                title: 'Profile & Invoice PDF Header',
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.lightGreen,
                      backgroundImage: (provider.profileImagePath.isNotEmpty &&
                              File(provider.profileImagePath).existsSync())
                          ? FileImage(File(provider.profileImagePath))
                          : null,
                      child: (provider.profileImagePath.isEmpty ||
                              !File(provider.profileImagePath).existsSync())
                          ? const Icon(Icons.person, color: AppColors.primaryGreen, size: 20)
                          : null,
                    ),
                    title: const Text('Edit Profile Details'),
                    subtitle: Text(
                      (provider.profileName.isEmpty && provider.profileCompanyName.isEmpty)
                          ? 'Name, Company Name & Photo (Optional)'
                          : [
                              if (provider.profileName.isNotEmpty) provider.profileName,
                              if (provider.profileCompanyName.isNotEmpty)
                                provider.profileCompanyName,
                            ].join(' • '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showProfileDialog(context, provider),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.badge_outlined, color: AppColors.primaryGreen),
                    title: const Text('Show Name in Invoice PDF'),
                    value: provider.showProfileNameInPdf,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: provider.setShowProfileNameInPdf,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.business_outlined, color: AppColors.primaryGreen),
                    title: const Text('Show Company Name in Invoice PDF'),
                    value: provider.showProfileCompanyInPdf,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: provider.setShowProfileCompanyInPdf,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.photo_camera_outlined, color: AppColors.primaryGreen),
                    title: const Text('Show Profile Photo in Invoice PDF'),
                    value: provider.showProfilePhotoInPdf,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: provider.setShowProfilePhotoInPdf,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Data & Backup Card
              _SectionCard(
                title: 'Data & Database',
                children: [
                  ListTile(
                    leading: const Icon(Icons.backup_rounded, color: AppColors.primaryGreen),
                    title: const Text('Backup & Restore'),
                    subtitle: const Text('Export or import .tnbackup file'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BackupRestoreScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.storage_rounded, color: AppColors.primaryGreen),
                    title: const Text('Database Summary'),
                    subtitle: Text(
                      'Parties: ${provider.parties.length} • Implements: ${provider.implementsList.length} • '
                      'Works: ${provider.workEntries.length} • Invoices: ${provider.invoices.length}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline, color: AppColors.primaryGreen),
                    title: const Text('Application Info'),
                    subtitle: const Text('${AppConstants.appName} v${AppConstants.appVersion} (Offline SQLite)'),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Clear Application Data
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.pendingRed.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.pendingRed.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Danger Zone',
                      style: TextStyle(
                        color: AppColors.pendingRed,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Export a full .tnbackup before clearing application data. Clearing removes all parties, implements, works, invoices, and payments.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.pendingRed),
                        icon: const Icon(Icons.delete_forever_rounded),
                        label: const Text('Clear Application Data'),
                        onPressed: () async {
                          final firstConfirm = await showConfirmationDialog(
                            context,
                            title: 'Export Backup First?',
                            message:
                                'Clearing application data permanently deletes all local records. We strongly recommend exporting a backup first. Continue to clear all data?',
                            confirmLabel: 'Yes, Continue',
                            isDestructive: true,
                          );
                          if (!firstConfirm || !context.mounted) return;

                          final finalConfirm = await showConfirmationDialog(
                            context,
                            title: 'Final Confirmation',
                            message:
                                'Are you completely sure you want to erase all Tractor Nanban data on this device?',
                            confirmLabel: 'Erase Everything',
                            isDestructive: true,
                          );
                          if (finalConfirm && context.mounted) {
                            await provider.clearAllAppData();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('All application data cleared.')),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.borderLight),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

