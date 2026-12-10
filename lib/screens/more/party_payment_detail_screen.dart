import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_item_model.dart';
import '../../models/invoice_model.dart';
import '../../models/party_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';

class PartyPaymentDetailScreen extends StatefulWidget {
  final PartyModel party;

  const PartyPaymentDetailScreen({super.key, required this.party});

  @override
  State<PartyPaymentDetailScreen> createState() => _PartyPaymentDetailScreenState();
}

class _PartyPaymentDetailScreenState extends State<PartyPaymentDetailScreen> {
  Map<String, List<InvoiceItemModel>> _itemsByInvoice = {};

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final partyItems =
        await context.read<AppProvider>().db.getInvoiceItemsForParty(widget.party.id);
    final grouped = <String, List<InvoiceItemModel>>{};
    for (final item in partyItems) {
      grouped.putIfAbsent(item.invoiceId, () => []).add(item);
    }
    if (mounted) setState(() => _itemsByInvoice = grouped);
  }

  Future<void> _showMarkAsPaidDialog(InvoiceModel invoice, int remainingPaise) async {
    String selectedMethod = AppConstants.paymentMethodCash;
    DateTime paymentDate = DateTime.now();
    final amountCtrl = TextEditingController(
      text: (remainingPaise % 100 == 0)
          ? (remainingPaise ~/ 100).toString()
          : (remainingPaise / 100).toStringAsFixed(2),
    );
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Record Payment', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoice: ${invoice.invoiceNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Outstanding: ${Formatters.formatPaise(remainingPaise)}',
                  style: const TextStyle(
                    color: AppColors.pendingRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Select Payment Method', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('Cash'),
                        selected: selectedMethod == AppConstants.paymentMethodCash,
                        selectedColor: AppColors.lightGreen,
                        onSelected: (_) =>
                            setDialogState(() => selectedMethod = AppConstants.paymentMethodCash),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('UPI'),
                        selected: selectedMethod == AppConstants.paymentMethodUpi,
                        selectedColor: AppColors.lightGreen,
                        onSelected: (_) =>
                            setDialogState(() => selectedMethod = AppConstants.paymentMethodUpi),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                  decoration: const InputDecoration(
                    labelText: 'Payment Amount (₹)',
                    prefixText: '₹ ',
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount';
                    }
                    final paise = Formatters.rupeesToPaise(parsed);
                    if (paise > remainingPaise) {
                      return 'Cannot exceed balance (${Formatters.formatPaise(remainingPaise)})';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);
                    final initial = paymentDate.isAfter(today) ? today : paymentDate;
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: initial,
                      firstDate: DateTime(2020),
                      lastDate: today,
                    );
                    if (picked != null) {
                      setDialogState(() => paymentDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text('Date: ${Formatters.formatDate(paymentDate)}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                FocusScope.of(ctx).unfocus();
                Navigator.of(ctx).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  FocusScope.of(ctx).unfocus();
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text('Confirm Payment'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final amountPaise = Formatters.rupeesToPaise(double.parse(amountCtrl.text.trim()));
      await context.read<AppProvider>().recordPayment(
            invoice: invoice,
            amountPaise: amountPaise,
            paymentMethod: selectedMethod,
            paymentDate: paymentDate,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Recorded ${Formatters.formatPaise(amountPaise)} via $selectedMethod',
            ),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    }
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      amountCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final partyInvoices = provider.invoicesForParty(widget.party.id);
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.party.displayName,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Generated Bills & Payment Records',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: partyInvoices.isEmpty
                      ? const Center(
                          child: Text(
                            'No bills generated for this party yet.',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 14.5),
                          ),
                        )
                      : ListView.separated(
                          itemCount: partyInvoices.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final inv = partyInvoices[index];
                            final paidPaise = provider.getPaidAmountForInvoiceSync(inv.id);
                            final remainingPaise = provider.getRemainingBalanceForInvoiceSync(inv);
                            final isFullyPaid = remainingPaise == 0;
                            final items = _itemsByInvoice[inv.id] ?? [];
                            final summary = items.isEmpty
                                ? 'Invoice items'
                                : items.map((e) => e.workNameSnapshot).toSet().join(', ');
                            final invPayments =
                                provider.payments.where((p) => p.invoiceId == inv.id).toList();

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isFullyPaid ? AppColors.softGreenTint : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isFullyPaid
                                      ? AppColors.primaryGreen
                                      : AppColors.borderLight,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: AppColors.shadowColor,
                                    blurRadius: 5,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        inv.invoiceNumber,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: AppColors.primaryGreen,
                                        ),
                                      ),
                                      Text(
                                        Formatters.formatIsoDate(
                                          inv.invoiceDate,
                                          pattern: provider.dateFormat,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    summary,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Total: ${Formatters.formatPaise(inv.totalAmountPaise)}',
                                            style: const TextStyle(fontWeight: FontWeight.w700),
                                          ),
                                          Text(
                                            'Paid: ${Formatters.formatPaise(paidPaise)}',
                                            style: const TextStyle(
                                              color: AppColors.earningsGreen,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (!isFullyPaid)
                                            Text(
                                              'Balance: ${Formatters.formatPaise(remainingPaise)}',
                                              style: const TextStyle(
                                                color: AppColors.pendingRed,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (isFullyPaid)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryGreen,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.check_circle,
                                                  color: Colors.white, size: 16),
                                              SizedBox(width: 4),
                                              Text(
                                                'Paid',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        ElevatedButton(
                                          onPressed: () =>
                                              _showMarkAsPaidDialog(inv, remainingPaise),
                                          child: const Text('Mark as Paid'),
                                        ),
                                    ],
                                  ),
                                  if (invPayments.isNotEmpty) ...[
                                    const Divider(height: 16),
                                    ...invPayments.map((p) => Padding(
                                          padding: const EdgeInsets.only(bottom: 3),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${p.paymentMethod} • ${Formatters.formatIsoDate(p.paymentDate, pattern: provider.dateFormat)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.secondaryText,
                                                ),
                                              ),
                                              Text(
                                                Formatters.formatPaise(p.amountPaise),
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.earningsGreen,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

