import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/party_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import 'party_payment_detail_screen.dart';

class PaymentStatusScreen extends StatefulWidget {
  const PaymentStatusScreen({super.key});

  @override
  State<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends State<PaymentStatusScreen> {
  PartyModel? _selectedDropdownParty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final parties = provider.parties;
          if (_selectedDropdownParty != null &&
              !parties.any((p) => p.id == _selectedDropdownParty!.id)) {
            _selectedDropdownParty = null;
          }
          final visibleParties =
              _selectedDropdownParty == null ? parties : [_selectedDropdownParty!];

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Payment Status',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PartyModel?>(
                  initialValue: _selectedDropdownParty,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.groups, color: AppColors.primaryGreen),
                    hintText: 'Select Party',
                  ),
                  items: [
                    const DropdownMenuItem<PartyModel?>(
                      value: null,
                      child: Text('All Parties'),
                    ),
                    ...parties.map((p) => DropdownMenuItem<PartyModel?>(
                          value: p,
                          child: Text(p.displayName, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (val) => setState(() => _selectedDropdownParty = val),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: visibleParties.isEmpty
                      ? const Center(
                          child: Text(
                            'No parties found.',
                            style: TextStyle(color: AppColors.secondaryText),
                          ),
                        )
                      : ListView.separated(
                          itemCount: visibleParties.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final party = visibleParties[index];
                            return Material(
                              color: index == 0 ? AppColors.lightGreen : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PartyPaymentDetailScreen(party: party),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.borderLight),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          party.displayName,
                                          style: const TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryText,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right,
                                          color: AppColors.primaryText),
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

