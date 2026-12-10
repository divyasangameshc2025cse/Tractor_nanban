import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/party_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_app_bar.dart';
import 'party_work_screen.dart';

class PartyScreen extends StatefulWidget {
  const PartyScreen({super.key});

  @override
  State<PartyScreen> createState() => _PartyScreenState();
}

class _PartyScreenState extends State<PartyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _refController = TextEditingController();
  final _nameFocus = FocusNode();
  bool _isSaving = false;
  bool _showAddForm = false;

  @override
  void dispose() {
    _nameController.dispose();
    _refController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _saveParty() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await context.read<AppProvider>().addParty(
            name: _nameController.text.trim(),
            reference: _refController.text.trim(),
          );
      _nameController.clear();
      _refController.clear();
      FocusScope.of(context).unfocus();
      setState(() => _showAddForm = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Party saved successfully'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showEditPartyDialog(PartyModel party) async {
    final nameCtrl = TextEditingController(text: party.name);
    final refCtrl = TextEditingController(text: party.reference);
    final editKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Edit Party', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Form(
          key: editKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Party Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter party name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: refCtrl,
                decoration: const InputDecoration(labelText: 'Party Reference (Location / Village)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              FocusScope.of(ctx).unfocus();
              Navigator.of(ctx).pop(false);
              await _confirmDeleteOrArchive(party);
            },
            child: const Text('Archive / Delete', style: TextStyle(color: AppColors.pendingRed)),
          ),
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.of(ctx).pop(false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (editKey.currentState!.validate()) {
                FocusScope.of(ctx).unfocus();
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      await context.read<AppProvider>().updateParty(
            party,
            name: nameCtrl.text.trim(),
            reference: refCtrl.text.trim(),
          );
    }
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      nameCtrl.dispose();
      refCtrl.dispose();
    });
  }

  Future<void> _confirmDeleteOrArchive(PartyModel party) async {
    final provider = context.read<AppProvider>();
    final hasHistory = await provider.db.partyHasHistory(party.id);
    if (!mounted) return;

    final confirmed = await showConfirmationDialog(
      context,
      title: hasHistory ? 'Archive Party?' : 'Delete Party?',
      message: hasHistory
          ? '"${party.displayName}" has work or invoice history. It will be archived so financial records stay intact.'
          : 'Permanently delete "${party.displayName}"?',
      confirmLabel: hasHistory ? 'Archive' : 'Delete',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      await provider.deleteOrArchiveParty(party.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final parties = provider.parties;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header row
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          s.partyTitle,
                          style: const TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.55,
                      ),
                      child: Material(
                        color: AppColors.lightGreen,
                        elevation: 2,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            setState(() {
                              _showAddForm = !_showAddForm;
                              if (_showAddForm) {
                                _nameController.clear();
                                _refController.clear();
                                _nameFocus.requestFocus();
                              } else {
                                FocusScope.of(context).unfocus();
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _showAddForm ? s.close : s.addParty,
                                style: const TextStyle(
                                  color: AppColors.primaryText,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Inline Add Party Form Card (shown only when + Add Party is tapped)
                if (_showAddForm) ...[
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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.partyName,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nameController,
                          focusNode: _nameFocus,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(hintText: 'e.g. Ram'),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Please enter party name' : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.partyReference,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _refController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(hintText: 'e.g. CBE, Pollachi'),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveParty,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 11),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(s.save),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                  const SizedBox(height: 18),
                ],
                const Divider(),
                const SizedBox(height: 10),

                // Party List
                if (parties.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Column(
                      children: [
                        Icon(Icons.groups_outlined, size: 48, color: AppColors.secondaryText),
                        SizedBox(height: 8),
                        Text(
                          'No parties added yet.\nAdd a customer above to record work.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.secondaryText, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: parties.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final party = parties[index];
                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PartyWorkScreen(party: party),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    party.displayName,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.primaryGreen),
                                  tooltip: 'Edit Party',
                                  onPressed: () => _showEditPartyDialog(party),
                                  visualDensity: VisualDensity.compact,
                                ),
                                const Icon(Icons.chevron_right, color: AppColors.secondaryText),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

