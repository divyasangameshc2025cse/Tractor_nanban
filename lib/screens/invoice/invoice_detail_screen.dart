import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_item_model.dart';
import '../../models/invoice_model.dart';
import '../../providers/app_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/custom_app_bar.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final InvoiceModel invoice;

  const InvoiceDetailScreen({super.key, required this.invoice});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  final PdfService _pdfService = PdfService();
  List<InvoiceItemModel> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final items = await context.read<AppProvider>().getInvoiceItems(widget.invoice.id);
    if (mounted) {
      setState(() {
        _items = items;
        _loading = false;
      });
    }
  }

  Future<void> _downloadPdf(AppProvider provider) async {
    final payments = provider.payments.where((p) => p.invoiceId == widget.invoice.id).toList();
    final bytes = await _pdfService.buildInvoicePdf(
      invoice: widget.invoice,
      items: _items,
      payments: payments,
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
      widget.invoice,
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
            content: Text('Downloaded $pdfFileName'),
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
          final payments = provider.payments.where((p) => p.invoiceId == widget.invoice.id).toList();
          final paidPaise = payments.fold<int>(0, (s, p) => s + p.amountPaise);
          final balancePaise = (widget.invoice.totalAmountPaise - paidPaise).clamp(0, widget.invoice.totalAmountPaise);
          final invDate = DateTime.tryParse(widget.invoice.invoiceDate) ?? DateTime.now();

          if (_loading) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.invoice.invoiceNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          Text(
                            Formatters.formatDate(invDate, pattern: provider.dateFormat),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.invoice.partyDisplayWithParens,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Line items table
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text('Work Name',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('Time/Trips',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('Rate',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text('Amount',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                            ),
                          ],
                        ),
                      ),
                      ..._items.map((item) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: AppColors.borderLight)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.workNameSnapshot,
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                      Text(
                                        Formatters.formatIsoDate(item.workDate, pattern: provider.dateFormat),
                                        style: const TextStyle(fontSize: 11, color: AppColors.secondaryText),
                                      ),
                                    ],
                                  ),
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
                                    Formatters.formatPaise(item.unitRateSnapshotPaise),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    Formatters.formatPaise(item.amountPaise),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.earningsGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            if (widget.invoice.discountAmountPaise > 0) ...[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Subtotal', style: TextStyle(color: AppColors.secondaryText)),
                                  Text(
                                    Formatters.formatPaise(widget.invoice.subtotalPaise),
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Discount', style: TextStyle(color: AppColors.secondaryText)),
                                  Text(
                                    '- ${Formatters.formatPaise(widget.invoice.discountAmountPaise)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.pendingRed,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                            ],
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Grand Total',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                                Text(
                                  Formatters.formatPaise(widget.invoice.totalAmountPaise),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total Paid', style: TextStyle(color: AppColors.secondaryText)),
                                Text(
                                  Formatters.formatPaise(paidPaise),
                                  style: const TextStyle(
                                    color: AppColors.earningsGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Balance Due', style: TextStyle(fontWeight: FontWeight.w600)),
                                Text(
                                  Formatters.formatPaise(balancePaise),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: balancePaise > 0
                                        ? AppColors.pendingRed
                                        : AppColors.earningsGreen,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Payment History for this invoice
                if (payments.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Payment History',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...payments.map((p) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.paymentMethod,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  Formatters.formatIsoDate(p.paymentDate, pattern: provider.dateFormat),
                                  style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
                                ),
                              ],
                            ),
                            Text(
                              Formatters.formatPaise(p.amountPaise),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.earningsGreen,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      )),
                ],

                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pdfService.printInvoice(
                          invoice: widget.invoice,
                          items: _items,
                          payments: payments,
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
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _pdfService.shareInvoicePdf(
                    invoice: widget.invoice,
                    items: _items,
                    payments: payments,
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
            ),
          );
        },
      ),
    );
  }
}
