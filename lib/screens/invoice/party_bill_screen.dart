import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/party_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import 'select_work_screen.dart';

class PartyBillScreen extends StatefulWidget {
  const PartyBillScreen({super.key});

  @override
  State<PartyBillScreen> createState() => _PartyBillScreenState();
}

class _PartyBillScreenState extends State<PartyBillScreen> {
  PartyModel? _selectedParty;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final allParties = provider.parties;
          final filtered = _searchQuery.trim().isEmpty
              ? allParties
              : allParties.where((p) {
                  final q = _searchQuery.toLowerCase();
                  return p.name.toLowerCase().contains(q) ||
                      p.reference.toLowerCase().contains(q);
                }).toList();

          if (_selectedParty != null && !allParties.any((p) => p.id == _selectedParty!.id)) {
            _selectedParty = null;
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.partyBill,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),

                // All Party dropdown
                DropdownButtonFormField<PartyModel?>(
                  initialValue: _selectedParty,
                  isExpanded: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.groups, color: AppColors.primaryGreen),
                    hintText: s.allParty,
                  ),
                  items: [
                    DropdownMenuItem<PartyModel?>(
                      value: null,
                      child: Text(s.allParty),
                    ),
                    ...allParties.map((p) => DropdownMenuItem<PartyModel?>(
                          value: p,
                          child: Text(p.displayWithParens, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (val) => setState(() => _selectedParty = val),
                ),
                const SizedBox(height: 10),

                // Search filter
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search party name or location...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.secondaryText),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),

                // Party list
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No matching parties found.',
                            style: TextStyle(color: AppColors.secondaryText),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final party = filtered[index];
                            final isSelected = _selectedParty?.id == party.id;
                            final unbilledCount = provider.unbilledWorksForParty(party.id).length;

                            return Material(
                              color: isSelected ? AppColors.lightGreen : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(() => _selectedParty = party),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primaryGreen
                                          : AppColors.borderLight,
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              party.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primaryText,
                                              ),
                                            ),
                                            if (party.reference.trim().isNotEmpty)
                                              Text(
                                                '(${party.reference.trim()})',
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  color: AppColors.secondaryText,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (unbilledCount > 0)
                                        Container(
                                          margin: const EdgeInsets.only(right: 8),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryGreen.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            '$unbilledCount unbilled',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primaryGreen,
                                            ),
                                          ),
                                        ),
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
                const SizedBox(height: 12),

                // Next: Select Work button
                ElevatedButton.icon(
                  onPressed: _selectedParty == null
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SelectWorkScreen(party: _selectedParty!),
                            ),
                          );
                        },
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Next : Select Work'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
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

