import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import 'history_report_screen.dart';
import 'party_bill_screen.dart';
import 'tally_party_screen.dart';

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppProvider>().strings;
    return Scaffold(
      appBar: CustomAppBar(
        trailing: IconButton(
          icon: const Icon(Icons.receipt_long_rounded, color: Colors.white),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HistoryReportScreen()),
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.invoiceTitle,
              style: const TextStyle(
                color: AppColors.primaryGreen,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            _InvoiceOptionCard(
              backgroundColor: AppColors.lightGreen,
              iconBgColor: AppColors.primaryGreen,
              icon: Icons.groups_rounded,
              title: s.partyBill,
              subtitle: s.partyBillSub,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PartyBillScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _InvoiceOptionCard(
              backgroundColor: AppColors.historyCardBg,
              iconBgColor: AppColors.historyIconBg,
              icon: Icons.history_rounded,
              title: s.historyReport,
              subtitle: s.historyReportSub,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HistoryReportScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _InvoiceOptionCard(
              backgroundColor: Colors.white,
              iconBgColor: AppColors.primaryGreen,
              icon: Icons.fact_check_rounded,
              title: s.tallyTitle,
              subtitle: s.tallySub,
              borderColor: AppColors.borderLight,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TallyPartyScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceOptionCard extends StatelessWidget {
  final Color backgroundColor;
  final Color iconBgColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? borderColor;
  final VoidCallback onTap;

  const _InvoiceOptionCard({
    required this.backgroundColor,
    required this.iconBgColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      elevation: 2,
      shadowColor: AppColors.shadowColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: borderColor != null
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor!),
                )
              : null,
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: iconBgColor,
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 28, color: AppColors.primaryText),
            ],
          ),
        ),
      ),
    );
  }
}

