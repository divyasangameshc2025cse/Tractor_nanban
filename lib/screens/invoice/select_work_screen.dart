import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_item_model.dart';
import '../../models/invoice_model.dart';
import '../../models/party_model.dart';
import '../../models/work_model.dart';
import '../../providers/app_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/custom_app_bar.dart';

class SelectWorkScreen extends StatefulWidget {
  final PartyModel party;

  const SelectWorkScreen({super.key, required this.party});

  @override
  State<SelectWorkScreen> createState() => _SelectWorkScreenState();
}

class _SelectWorkScreenState extends State<SelectWorkScreen> {
  bool _isCustomSelect = false;
  final Set<String> _selectedWorkIds = {};
  final _discountController = TextEditingController();
  bool _isGenerating = false;

  InvoiceModel? _generatedInvoice;
  List<InvoiceItemModel> _generatedItems = [];
  final PdfService _pdfService = PdfService();

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  int get _discountPaise {
    final rupees = double.tryParse(_discountController.text.trim()) ?? 0;
    if (rupees <= 0) return 0;
    return Formatters.rupeesToPaise(rupees);
  }

  Future<void> _generateBill(List<WorkModel> unbilledWorks) async {
    final chosen = _isCustomSelect
        ? unbilledWorks.where((w) => _selectedWorkIds.contains(w.id)).toList()
        : unbilledWorks;

    if (chosen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one unbilled work entry.'),
          backgroundColor: AppColors.pendingRed,
        ),
      );
      return;
    }

    final subtotalPaise = chosen.fold<int>(0, (sum, w) => sum + w.totalAmountPaise);
    final discountPaise = _discountPaise;
    if (discountPaise > subtotalPaise) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Discount cannot be greater than the subtotal amount.'),
          backgroundColor: AppColors.pendingRed,
        ),
      );
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final provider = context.read<AppProvider>();
      final invoice = await provider.generateInvoice(
        party: widget.party,
        selectedWorks: chosen,
        discountAmountPaise: discountPaise,
      );
      final items = await provider.getInvoiceItems(invoice.id);
      if (mounted) {
        setState(() {
          _generatedInvoice = invoice;
          _generatedItems = items;
          _selectedWorkIds.clear();
          _discountController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invoice ${invoice.invoiceNumber} generated!'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.pendingRed),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _downloadPdf(AppProvider provider) async {
    if (_generatedInvoice == null) return;
    final bytes = await _pdfService.buildInvoicePdf(
      invoice: _generatedInvoice!,
      items: _generatedItems,
      dateFormat: provider.dateFormat,
      gpayUpiId: provider.gpayUpiId,
      gpayPayeeName: provider.gpayPayeeName,
      upiRedirectUrl: provider.upiRedirectUrl,
      languageCode: provider.languageCode,
      profileName: provider.profileName,
      profileCompanyName: provider.profileCompanyName,
      profileImagePath: provider.profileImagePath,
      showProfileName: provider.showProfileNameInPdf,
      showProfileCompany: provider.showProfileCompanyInPdf,
      showProfilePhoto: provider.showProfilePhotoInPdf,
    );
    final pdfFileName = PdfService.buildPdfFileName(
      _generatedInvoice!,
      dateFormat: provider.dateFormat,
    );
    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Invoice PDF',
      fileName: pdfFileName,
      allowedExtensions: ['pdf'],
      bytes: bytes,
    );
    if (savedUri != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved PDF: $pdfFileName'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final unbilled = provider.unbilledWorksForParty(widget.party.id);
          final selectedList = _isCustomSelect
              ? unbilled.where((w) => _selectedWorkIds.contains(w.id)).toList()
              : unbilled;
          final subtotalPaise =
              selectedList.fold<int>(0, (sum, w) => sum + w.totalAmountPaise);
          final discountPaise = _discountPaise;
          final finalTotalPaise = (subtotalPaise - discountPaise).clamp(0, subtotalPaise);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Select Work',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Party: ${widget.party.displayWithParens}',
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppColors.secondaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),

                // All Work / Custom Select Toggle
                Row(
                  children: [
                    Expanded(
                      child: _SelectionModeChip(
                        label: 'All Work',
                        showCheck: !_isCustomSelect,
                        isSelected: !_isCustomSelect,
                        onTap: () => setState(() => _isCustomSelect = false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SelectionModeChip(
                        label: 'Custom Select',
                        showCheck: _isCustomSelect,
                        isSelected: _isCustomSelect,
                        onTap: () => setState(() => _isCustomSelect = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Unbilled Work List Box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: unbilled.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Text(
                              'No unbilled work entries for this party.',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 14),
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            ...unbilled.map((w) {
                              final checked =
                                  !_isCustomSelect || _selectedWorkIds.contains(w.id);
                              return InkWell(
                                onTap: _isCustomSelect
                                    ? () {
                                        setState(() {
                                          if (_selectedWorkIds.contains(w.id)) {
                                            _selectedWorkIds.remove(w.id);
                                          } else {
                                            _selectedWorkIds.add(w.id);
                                          }
                                        });
                                      }
                                    : null,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    children: [
                                      Checkbox(
                                        value: checked,
                                        activeColor: AppColors.primaryGreen,
                                        visualDensity: VisualDensity.compact,
                                        onChanged: _isCustomSelect
                                            ? (val) {
                                                setState(() {
                                                  if (val == true) {
                                                    _selectedWorkIds.add(w.id);
                                                  } else {
                                                    _selectedWorkIds.remove(w.id);
                                                  }
                                                });
                                              }
                                            : null,
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          w.displayWorkName,
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          w.displayQuantityForInvoice,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.secondaryText,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          Formatters.formatPaise(w.totalAmountPaise),
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.earningsGreen,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        Formatters.formatIsoDate(
                                          w.workDate,
                                          pattern: provider.dateFormat,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Subtotal:',
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                                ),
                                Text(
                                  Formatters.formatPaise(subtotalPaise),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _discountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                              ],
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Discount Amount (₹)',
                                hintText: '0',
                                prefixText: '₹ ',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Final Total:',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                                ),
                                Text(
                                  Formatters.formatPaise(finalTotalPaise),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16.5,
                                    color: discountPaise > subtotalPaise
                                        ? AppColors.pendingRed
                                        : AppColors.primaryGreen,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),

                // Generate Bill Button
                ElevatedButton.icon(
                  onPressed: (_isGenerating || selectedList.isEmpty)
                      ? null
                      : () => _generateBill(unbilled),
                  icon: const Icon(Icons.receipt_long_rounded),
                  label: Text(_isGenerating ? 'Generating...' : 'Generate Bill'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),

                // Generated Bill Preview Card
                if (_generatedInvoice != null) ...[
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderLight),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadowColor,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                          decoration: const BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _generatedInvoice!.partyNameSnapshot,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              if (_generatedInvoice!.partyReferenceSnapshot.trim().isNotEmpty)
                                Text(
                                  '(${_generatedInvoice!.partyReferenceSnapshot})',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              const SizedBox(height: 2),
                              Text(
                                _generatedInvoice!.invoiceNumber,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          color: AppColors.softGreenTint,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          child: const Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text('Work Name',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text('Time/Trips',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text('Amount',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text('Date',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              ),
                            ],
                          ),
                        ),
                        ..._generatedItems.map((item) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(item.workNameSnapshot,
                                      style: const TextStyle(fontSize: 12.5)),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(item.displayQuantityOrDuration,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12.5)),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    Formatters.formatPaise(item.amountPaise),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    Formatters.formatIsoDate(
                                      item.workDate,
                                      pattern: provider.dateFormat,
                                    ),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                          decoration: const BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(13)),
                          ),
                          child: Column(
                            children: [
                              if (_generatedInvoice!.discountAmountPaise > 0) ...[
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Subtotal:', style: TextStyle(fontSize: 13.5)),
                                    Text(
                                      Formatters.formatPaise(_generatedInvoice!.subtotalPaise),
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Discount:', style: TextStyle(fontSize: 13.5)),
                                    Text(
                                      '- ${Formatters.formatPaise(_generatedInvoice!.discountAmountPaise)}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.pendingRed,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 10),
                              ],
                              Text(
                                'Grand Total : ${Formatters.formatPaise(_generatedInvoice!.totalAmountPaise)}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pdfService.printInvoice(
                            invoice: _generatedInvoice!,
                            items: _generatedItems,
                            dateFormat: provider.dateFormat,
                            gpayUpiId: provider.gpayUpiId,
                            gpayPayeeName: provider.gpayPayeeName,
                            upiRedirectUrl: provider.upiRedirectUrl,
                            languageCode: provider.languageCode,
                            profileName: provider.profileName,
                            profileCompanyName: provider.profileCompanyName,
                            profileImagePath: provider.profileImagePath,
                            showProfileName: provider.showProfileNameInPdf,
                            showProfileCompany: provider.showProfileCompanyInPdf,
                            showProfilePhoto: provider.showProfilePhotoInPdf,
                          ),
                          icon: const Icon(Icons.print_outlined),
                          label: const Text('Print'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _downloadPdf(provider),
                          icon: const Icon(Icons.download_rounded),
                          label: const Text('Download PDF'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _pdfService.shareInvoicePdf(
                      invoice: _generatedInvoice!,
                      items: _generatedItems,
                      dateFormat: provider.dateFormat,
                      gpayUpiId: provider.gpayUpiId,
                      gpayPayeeName: provider.gpayPayeeName,
                      upiRedirectUrl: provider.upiRedirectUrl,
                      languageCode: provider.languageCode,
                      profileName: provider.profileName,
                      profileCompanyName: provider.profileCompanyName,
                      profileImagePath: provider.profileImagePath,
                      showProfileName: provider.showProfileNameInPdf,
                      showProfileCompany: provider.showProfileCompanyInPdf,
                      showProfilePhoto: provider.showProfilePhotoInPdf,
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share PDF'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SelectionModeChip extends StatelessWidget {
  final String label;
  final bool showCheck;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectionModeChip({
    required this.label,
    required this.showCheck,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primaryGreen : Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showCheck) ...[
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
