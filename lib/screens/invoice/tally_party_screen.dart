import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import 'tally_detail_screen.dart';

class TallyPartyScreen extends StatelessWidget {
  const TallyPartyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final parties = provider.parties;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.tallyTitle,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.tallySelectPartySub,
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 13.5),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: parties.isEmpty
                      ? Center(
                          child: Text(
                            s.noPartiesAvailable,
                            style: const TextStyle(color: AppColors.secondaryText),
                          ),
                        )
                      : ListView.separated(
                          itemCount: parties.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final party = parties[index];
                            final untalliedBillsCount = provider
                                .invoicesForParty(party.id)
                                .where((inv) => provider.getRemainingBalanceForInvoiceSync(inv) > 0)
                                .length;

                            return Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => TallyDetailScreen(party: party),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
                                      if (untalliedBillsCount > 0)
                                        Text(
                                          '$untalliedBillsCount ${untalliedBillsCount == 1 ? s.billDue : s.billsDue}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.pendingRed,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        )
                                      else if (provider.invoicesForParty(party.id).isNotEmpty)
                                        Text(
                                          s.allTallied,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.earningsGreen,
                                            fontWeight: FontWeight.w600,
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
              ],
            ),
          );
        },
      ),
    );
  }
}

