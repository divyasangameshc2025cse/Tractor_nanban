import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_item_model.dart';
import '../../models/invoice_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import 'invoice_detail_screen.dart';

class HistoryReportScreen extends StatefulWidget {
  const HistoryReportScreen({super.key});

  @override
  State<HistoryReportScreen> createState() => _HistoryReportScreenState();
}

class _HistoryReportScreenState extends State<HistoryReportScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  List<InvoiceModel>? _filteredInvoices;
  Map<String, List<InvoiceItemModel>> _itemsByInvoice = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _applyFilter();
  }

  Future<void> _applyFilter() async {
    setState(() => _loading = true);
    final provider = context.read<AppProvider>();
    final invoices = await provider.db.getInvoices(
      startDate: _startDate,
      endDate: _endDate,
    );
    final allItems = await provider.db.getAllInvoiceItems();
    final grouped = <String, List<InvoiceItemModel>>{};
    for (final item in allItems) {
      grouped.putIfAbsent(item.invoiceId, () => []).add(item);
    }
    if (mounted) {
      setState(() {
        _filteredInvoices = invoices;
        _itemsByInvoice = grouped;
        _loading = false;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: (_startDate != null && _endDate != null)
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : DateTimeRange(start: now.subtract(const Duration(days: 30)), end: now),
    );
    if (range != null) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
      await _applyFilter();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final invoices = _filteredInvoices ?? [];
          final rangeLabel = (_startDate != null && _endDate != null)
              ? '${Formatters.formatDate(_startDate!, pattern: provider.dateFormat)} - ${Formatters.formatDate(_endDate!, pattern: provider.dateFormat)}'
              : 'Select Date Range';

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'History Report',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),

                // Date range selector & filter
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDateRange,
                        icon: const Icon(Icons.calendar_month_outlined, color: AppColors.primaryText),
                        label: Text(
                          rangeLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.primaryText),
                        ),
                      ),
                    ),
                    if (_startDate != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Clear Filter',
                        icon: const Icon(Icons.clear, color: AppColors.pendingRed),
                        onPressed: () async {
                          setState(() {
                            _startDate = null;
                            _endDate = null;
                          });
                          await _applyFilter();
                        },
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),

                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : invoices.isEmpty
                          ? const Center(
                              child: Text(
                                'No invoices found for the selected period.',
                                style: TextStyle(color: AppColors.secondaryText, fontSize: 14.5),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _applyFilter,
                              child: ListView.separated(
                                itemCount: invoices.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final inv = invoices[index];
                                  final items = _itemsByInvoice[inv.id] ?? [];
                                  final workSummary = items.isEmpty
                                      ? inv.invoiceNumber
                                      : items.map((e) => e.workNameSnapshot).toSet().join(', ');
                                  final invDt = DateTime.tryParse(inv.invoiceDate) ?? DateTime.now();

                                  return Material(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => InvoiceDetailScreen(invoice: inv),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: AppColors.borderLight),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 4,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    inv.partyNameSnapshot,
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.primaryText,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    workSummary,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: AppColors.secondaryText,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                Formatters.formatTime(
                                                  invDt,
                                                  use24Hour: provider.use24Hour,
                                                ),
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppColors.primaryText,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    Formatters.formatPaise(inv.totalAmountPaise),
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.earningsGreen,
                                                    ),
                                                  ),
                                                  Text(
                                                    Formatters.formatDate(
                                                      invDt,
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
                                            const SizedBox(width: 6),
                                            const Icon(Icons.chevron_right,
                                                color: AppColors.secondaryText),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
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

