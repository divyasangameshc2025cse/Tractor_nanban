import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/id_generator.dart';
import '../../models/invoice_item_model.dart';
import '../../models/invoice_model.dart';
import '../../models/party_model.dart';
import '../../models/payment_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';

class TallyDetailScreen extends StatefulWidget {
  final PartyModel party;

  const TallyDetailScreen({super.key, required this.party});

  @override
  State<TallyDetailScreen> createState() => _TallyDetailScreenState();
}

class _TallyDetailScreenState extends State<TallyDetailScreen> {
  final Set<String> _selectedInvoiceIds = {};
  Map<String, List<InvoiceItemModel>> _itemsByInvoice = {};
  bool _isSubmitting = false;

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
    if (mounted) {
      setState(() => _itemsByInvoice = grouped);
    }
  }

  Future<void> _onConfirmPressed(
    AppProvider provider,
    List<InvoiceModel> untalliedInvoices,
  ) async {
    final selectedInvoices =
        untalliedInvoices.where((inv) => _selectedInvoiceIds.contains(inv.id)).toList();
    if (selectedInvoices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one generated bill to tally.'),
          backgroundColor: AppColors.pendingRed,
        ),
      );
      return;
    }

    final totalPaise = selectedInvoices.fold<int>(
      0,
      (sum, inv) => sum + provider.getRemainingBalanceForInvoiceSync(inv),
    );
    String method = AppConstants.paymentMethodCash;
    DateTime paymentDate = DateTime.now();
    final batchId = IdGenerator.nextId();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Confirm Tally Payment', style: TextStyle(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Party: ${widget.party.displayName}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text('Selected Bills: ${selectedInvoices.length}'),
              Text(
                'Total Selected: ${Formatters.formatPaise(totalPaise)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.earningsGreen,
                ),
              ),
              const SizedBox(height: 14),
              const Text('Select Payment Method', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Cash'),
                      selected: method == AppConstants.paymentMethodCash,
                      selectedColor: AppColors.lightGreen,
                      onSelected: (_) =>
                          setDialogState(() => method = AppConstants.paymentMethodCash),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('UPI'),
                      selected: method == AppConstants.paymentMethodUpi,
                      selectedColor: AppColors.lightGreen,
                      onSelected: (_) =>
                          setDialogState(() => method = AppConstants.paymentMethodUpi),
                    ),
                  ),
                ],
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      int totalRecorded = 0;
      for (final inv in selectedInvoices) {
        final remaining = provider.getRemainingBalanceForInvoiceSync(inv);
        if (remaining <= 0) continue;
        final payment = PaymentModel(
          id: IdGenerator.nextId(),
          invoiceId: inv.id,
          partyId: inv.partyId,
          amountPaise: remaining,
          paymentMethod: method,
          paymentDate: paymentDate.toIso8601String(),
          notes: 'Tallied via Tally screen',
          tallyBatchId: batchId,
          createdAt: DateTime.now().toIso8601String(),
        );
        await provider.db.recordPayment(payment);
        totalRecorded += remaining;
      }

      if (totalRecorded > 0) {
        await provider.addNotification(
          title: 'Tally Payment Recorded',
          message:
              'Tallied ${Formatters.formatPaise(totalRecorded)} via $method for ${widget.party.name}.',
          category: 'payment',
        );
        await provider.refreshAll();
      }

      if (mounted) {
        setState(() => _selectedInvoiceIds.clear());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              totalRecorded > 0
                  ? 'Tallied ${Formatters.formatPaise(totalRecorded)} via $method'
                  : 'Selected bills were already tallied.',
            ),
            backgroundColor: totalRecorded > 0 ? AppColors.primaryGreen : AppColors.accentYellow,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          // Only show generated bills that still have an unpaid balance;
          // once tallied/paid in full, they disappear from the Tally list.
          final untalliedInvoices = provider
              .invoicesForParty(widget.party.id)
              .where((inv) => provider.getRemainingBalanceForInvoiceSync(inv) > 0)
              .toList();

          _selectedInvoiceIds.removeWhere(
            (id) => !untalliedInvoices.any((inv) => inv.id == id),
          );

          final selectedTotalPaise = untalliedInvoices
              .where((inv) => _selectedInvoiceIds.contains(inv.id))
              .fold<int>(0, (sum, inv) => sum + provider.getRemainingBalanceForInvoiceSync(inv));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tally to ${widget.party.name}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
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
                  child: untalliedInvoices.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Column(
                            children: [
                              Icon(Icons.check_circle_outline,
                                  size: 42, color: AppColors.primaryGreen),
                              SizedBox(height: 8),
                              Text(
                                'All generated bills for this party are tallied!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.primaryGreen,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...untalliedInvoices.map((inv) {
                              final isSelected = _selectedInvoiceIds.contains(inv.id);
                              final items = _itemsByInvoice[inv.id] ?? [];
                              final paidPaise = provider.getPaidAmountForInvoiceSync(inv.id);
                              final remainingPaise = provider.getRemainingBalanceForInvoiceSync(inv);

                              return InkWell(
                                onTap: () {
                                  setState(() {
                                    if (isSelected) {
                                      _selectedInvoiceIds.remove(inv.id);
                                    } else {
                                      _selectedInvoiceIds.add(inv.id);
                                    }
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primaryGreen
                                          : AppColors.borderLight,
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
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
                                                    fontSize: 14.5,
                                                    color: AppColors.primaryGreen,
                                                  ),
                                                ),
                                                Text(
                                                  Formatters.formatIsoDate(
                                                    inv.invoiceDate,
                                                    pattern: provider.dateFormat,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: AppColors.secondaryText,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            ...items.map((item) => Padding(
                                                  padding: const EdgeInsets.only(bottom: 2),
                                                  child: Row(
                                                    children: [
                                                      Expanded(
                                                        flex: 4,
                                                        child: Text(
                                                          item.workNameSnapshot,
                                                          style: const TextStyle(fontSize: 13),
                                                        ),
                                                      ),
                                                      Expanded(
                                                        flex: 2,
                                                        child: Text(
                                                          item.displayQuantityOrDuration,
                                                          textAlign: TextAlign.center,
                                                          style: const TextStyle(
                                                            fontSize: 12.5,
                                                            color: AppColors.pendingRed,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                        ),
                                                      ),
                                                      Expanded(
                                                        flex: 2,
                                                        child: Text(
                                                          Formatters.formatPaise(item.amountPaise),
                                                          textAlign: TextAlign.right,
                                                          style: const TextStyle(
                                                            fontSize: 12.5,
                                                            color: AppColors.earningsGreen,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )),
                                            const Divider(height: 12),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  paidPaise > 0
                                                      ? 'Bill: ${Formatters.formatPaise(inv.totalAmountPaise)} • Paid: ${Formatters.formatPaise(paidPaise)}'
                                                      : 'Bill Total: ${Formatters.formatPaise(inv.totalAmountPaise)}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.secondaryText,
                                                  ),
                                                ),
                                                Text(
                                                  'Due: ${Formatters.formatPaise(remainingPaise)}',
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.earningsGreen,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isSelected
                                                ? AppColors.primaryGreen
                                                : Colors.white,
                                            border: Border.all(
                                              color: AppColors.primaryGreen,
                                              width: 2,
                                            ),
                                          ),
                                          child: isSelected
                                              ? const Icon(Icons.check,
                                                  size: 15, color: Colors.white)
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            const Divider(height: 14),
                            Text(
                              'Total Amount Selected : ${Formatters.formatPaise(selectedTotalPaise)}',
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _onConfirmPressed(provider, untalliedInvoices),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryGreen,
                                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                                ),
                                child: const Text('Confirm'),
                              ),
                            ),
                          ],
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
