import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _companyController;
  late String _photoPath;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _nameController = TextEditingController(text: provider.profileName);
    _companyController = TextEditingController(text: provider.profileCompanyName);
    _photoPath = provider.profileImagePath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await FilePicker.pickFiles(type: FileType.image);
      if (picked.isEmpty) return;

      final file = picked.first;
      final bytes = await file.readAsBytes();

      final dir = await getApplicationDocumentsDirectory();
      final ext = p.extension(file.name).isNotEmpty ? p.extension(file.name) : '.png';
      final dest = File(
        p.join(dir.path, 'profile_photo_${DateTime.now().millisecondsSinceEpoch}$ext'),
      );
      await dest.writeAsBytes(bytes, flush: true);

      final oldPath = _photoPath;
      if (oldPath.isNotEmpty) {
        await FileImage(File(oldPath)).evict();
        final oldFile = File(oldPath);
        if (p.dirname(oldPath) == dir.path && await oldFile.exists()) {
          await oldFile.delete();
        }
      }

      if (!mounted) return;
      setState(() => _photoPath = dest.path);
      await context.read<AppProvider>().setProfileDetails(
            name: _nameController.text,
            companyName: _companyController.text,
            imagePath: dest.path,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update profile photo: $e'),
            backgroundColor: AppColors.pendingRed,
          ),
        );
      }
    }
  }

  Future<void> _removePhoto() async {
    final oldPath = _photoPath;
    if (oldPath.isNotEmpty) {
      await FileImage(File(oldPath)).evict();
      final dir = await getApplicationDocumentsDirectory();
      final oldFile = File(oldPath);
      if (p.dirname(oldPath) == dir.path && await oldFile.exists()) {
        await oldFile.delete();
      }
    }
    if (!mounted) return;
    setState(() => _photoPath = '');
    await context.read<AppProvider>().setProfileDetails(
          name: _nameController.text,
          companyName: _companyController.text,
          imagePath: '',
        );
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      await context.read<AppProvider>().setProfileDetails(
            name: _nameController.text,
            companyName: _companyController.text,
            imagePath: _photoPath,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile details saved'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final hasPhoto = _photoPath.isNotEmpty && File(_photoPath).existsSync();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                s.profileTitle,
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),

              // Profile Photo & Details Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadowColor,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickPhoto,
                      child: CircleAvatar(
                        radius: 44,
                        backgroundColor: Colors.white,
                        backgroundImage: hasPhoto ? FileImage(File(_photoPath)) : null,
                        child: !hasPhoto
                            ? const Icon(Icons.add_a_photo, color: AppColors.primaryGreen, size: 34)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: _pickPhoto,
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: Text(hasPhoto ? s.changePhoto : s.choosePhoto),
                        ),
                        if (hasPhoto)
                          TextButton.icon(
                            onPressed: _removePhoto,
                            icon: const Icon(Icons.delete_outline,
                                size: 18, color: AppColors.pendingRed),
                            label: Text(s.remove,
                                style: const TextStyle(color: AppColors.pendingRed)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: s.yourNameOptional,
                        hintText: 'e.g. Murugan',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _companyController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: s.companyNameOptional,
                        hintText: 'e.g. Sri Murugan Agro Works',
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        child: Text(_isSaving ? '...' : s.saveProfile),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text(
                  s.invoicePdfHeaderOptions,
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
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.badge_outlined, color: AppColors.primaryGreen),
                      title: Text(s.showNameInPdf),
                      value: provider.showProfileNameInPdf,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: provider.setShowProfileNameInPdf,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.business_outlined, color: AppColors.primaryGreen),
                      title: Text(s.showCompanyInPdf),
                      value: provider.showProfileCompanyInPdf,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: provider.setShowProfileCompanyInPdf,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary:
                          const Icon(Icons.photo_camera_outlined, color: AppColors.primaryGreen),
                      title: Text(s.showPhotoInPdf),
                      value: provider.showProfilePhotoInPdf,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: provider.setShowProfilePhotoInPdf,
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
