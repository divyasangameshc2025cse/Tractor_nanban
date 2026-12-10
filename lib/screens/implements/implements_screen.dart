import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/implement_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_app_bar.dart';

class ImplementsScreen extends StatefulWidget {
  const ImplementsScreen({super.key});

  @override
  State<ImplementsScreen> createState() => _ImplementsScreenState();
}

class _ImplementsScreenState extends State<ImplementsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _rateController = TextEditingController();
  final _nameFocus = FocusNode();
  bool _isSaving = false;
  bool _showAddForm = false;

  @override
  void dispose() {
    _nameController.dispose();
    _rateController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _saveNewImplement() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final rateRupees = double.parse(_rateController.text.trim());
      final ratePaise = Formatters.rupeesToPaise(rateRupees);
      await context.read<AppProvider>().addImplement(
            name: _nameController.text.trim(),
            hourlyRatePaise: ratePaise,
          );
      _nameController.clear();
      _rateController.clear();
      FocusScope.of(context).unfocus();
      setState(() => _showAddForm = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Implement saved successfully'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showEditDialog(ImplementModel item) async {
    final nameCtrl = TextEditingController(text: item.name);
    final rateCtrl = TextEditingController(
      text: (item.hourlyRatePaise % 100 == 0)
          ? (item.hourlyRatePaise ~/ 100).toString()
          : item.hourlyRateRupees.toString(),
    );
    final editKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Edit Implement', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Form(
          key: editKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Implement Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter implement name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Price Per Hour (₹)',
                  prefixText: '₹ ',
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a positive price';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Note: Changing the price only applies to future work. Existing work & invoices keep their original rate.',
                style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              FocusScope.of(ctx).unfocus();
              Navigator.of(ctx).pop(false);
              await _confirmDelete(item);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.pendingRed)),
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
      final ratePaise = Formatters.rupeesToPaise(double.parse(rateCtrl.text.trim()));
      await context.read<AppProvider>().updateImplement(
            item,
            name: nameCtrl.text.trim(),
            hourlyRatePaise: ratePaise,
          );
    }
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      nameCtrl.dispose();
      rateCtrl.dispose();
    });
  }

  Future<void> _confirmDelete(ImplementModel item) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete Implement?',
      message:
          'Remove "${item.name}" from active implements? Past work entries and generated invoices will remain preserved in history.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      await context.read<AppProvider>().deleteImplement(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name} removed from active list')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final items = provider.implementsList;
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
                          s.implementsTitle,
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
                                _rateController.clear();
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
                                _showAddForm ? s.close : s.addImplement,
                                style: const TextStyle(
                                  color: AppColors.primaryText,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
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

                // Inline Add Implement Form Card (shown only when + Add Implement is tapped)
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
                          s.implementName,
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
                          decoration: const InputDecoration(
                            hintText: 'e.g. 5 Kalapai, Rotavator',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Please enter implement name' : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          s.pricePerHour,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _rateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                          ],
                          decoration: const InputDecoration(
                            hintText: 'e.g. 1000',
                            prefixText: '₹ ',
                          ),
                          validator: (v) {
                            final parsed = double.tryParse(v?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Enter a valid positive price per hour';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveNewImplement,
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

                // Implements List
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Column(
                      children: [
                        Icon(Icons.agriculture_outlined, size: 48, color: AppColors.secondaryText),
                        SizedBox(height: 8),
                        Text(
                          'No implements added yet.\nAdd your tractor implements above.',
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
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: Formatters.formatPaise(item.hourlyRatePaise),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.earningsGreen,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: ' /Hr',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.primaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => _showEditDialog(item),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryGreen,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                minimumSize: const Size(64, 34),
                              ),
                              child: Text(s.edit, style: const TextStyle(fontSize: 13.5)),
                            ),
                          ],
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

