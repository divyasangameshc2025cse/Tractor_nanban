import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/implement_model.dart';
import '../../models/party_model.dart';
import '../../models/work_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/custom_app_bar.dart';

enum _WorkSortOption {
  addedNewest('Added (Newest)'),
  addedOldest('Added (Oldest)'),
  workDateNewest('Work Date (Newest)'),
  workDateOldest('Work Date (Oldest)'),
  amountHighLow('Amount (High → Low)'),
  amountLowHigh('Amount (Low → High)'),
  nameAZ('Name (A → Z)'),
  unbilledFirst('Unbilled First'),
  billedFirst('Billed First');

  final String label;
  const _WorkSortOption(this.label);
}

class PartyWorkScreen extends StatefulWidget {
  final PartyModel party;

  const PartyWorkScreen({super.key, required this.party});

  @override
  State<PartyWorkScreen> createState() => _PartyWorkScreenState();
}

class _PartyWorkScreenState extends State<PartyWorkScreen> {
  bool _isAddWorkOpen = false;
  _WorkSortOption _sortOption = _WorkSortOption.addedNewest;
  bool _isTrailerMode = false;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  // Implements mode controllers
  String? _selectedImplementId;
  final _hoursController = TextEditingController();
  final _minsController = TextEditingController();

  // Trailer mode controllers
  final _purposeController = TextEditingController();
  final _tripsController = TextEditingController();
  final _tripPriceController = TextEditingController();

  @override
  void dispose() {
    _hoursController.dispose();
    _minsController.dispose();
    _purposeController.dispose();
    _tripsController.dispose();
    _tripPriceController.dispose();
    super.dispose();
  }

  ImplementModel? _resolveSelectedImplement(List<ImplementModel> list) {
    if (_selectedImplementId == null) return null;
    for (final item in list) {
      if (item.id == _selectedImplementId) return item;
    }
    return null;
  }

  int get _calculatedImplementMinutes {
    final hrs = int.tryParse(_hoursController.text.trim()) ?? 0;
    final mins = int.tryParse(_minsController.text.trim()) ?? 0;
    return (hrs * 60) + mins;
  }

  int _calculatedImplementAmountPaise(ImplementModel? selectedImplement) {
    if (selectedImplement == null) return 0;
    final mins = _calculatedImplementMinutes;
    if (mins <= 0) return 0;
    return ((mins / 60.0) * selectedImplement.hourlyRatePaise).round();
  }

  int get _calculatedTrailerAmountPaise {
    final trips = int.tryParse(_tripsController.text.trim()) ?? 0;
    final price = double.tryParse(_tripPriceController.text.trim()) ?? 0;
    if (trips <= 0 || price <= 0) return 0;
    return trips * Formatters.rupeesToPaise(price);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _selectedDate.isAfter(today) ? today : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveWork() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chosenDay = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    if (chosenDay.isAfter(today)) {
      _showError('Future dates are not allowed. Please select today or a past date.');
      return;
    }

    final provider = context.read<AppProvider>();

    if (!_isTrailerMode) {
      final selectedImplement = _resolveSelectedImplement(provider.implementsList);
      if (selectedImplement == null) {
        _showError('Please select an implement.');
        return;
      }
      final hrs = int.tryParse(_hoursController.text.trim()) ?? 0;
      final mins = int.tryParse(_minsController.text.trim()) ?? 0;
      if (hrs < 0 || mins < 0 || mins >= 60) {
        _showError('Enter valid hours and minutes (0–59 mins).');
        return;
      }
      final totalMinutes = (hrs * 60) + mins;
      if (totalMinutes <= 0) {
        _showError('Duration must be greater than 0 minutes.');
        return;
      }

      setState(() => _isSaving = true);
      try {
        await provider.addImplementWork(
          partyId: widget.party.id,
          implement: selectedImplement,
          durationMinutes: totalMinutes,
          workDate: _selectedDate,
        );
        _hoursController.clear();
        _minsController.clear();
        setState(() {});
        if (mounted) {
          FocusScope.of(context).unfocus();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Implement work saved'),
              backgroundColor: AppColors.primaryGreen,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    } else {
      final purpose = _purposeController.text.trim();
      final trips = int.tryParse(_tripsController.text.trim()) ?? 0;
      final pricePerTrip = double.tryParse(_tripPriceController.text.trim()) ?? 0;

      if (purpose.isEmpty) {
        _showError('Please enter trailer purpose (e.g. Sand Transport).');
        return;
      }
      if (trips <= 0) {
        _showError('Number of trips must be greater than 0.');
        return;
      }
      if (pricePerTrip <= 0) {
        _showError('Price per trip must be greater than 0.');
        return;
      }

      setState(() => _isSaving = true);
      try {
        await provider.addTrailerWork(
          partyId: widget.party.id,
          purpose: purpose,
          tripCount: trips,
          pricePerTripPaise: Formatters.rupeesToPaise(pricePerTrip),
          workDate: _selectedDate,
        );
        _purposeController.clear();
        _tripsController.clear();
        _tripPriceController.clear();
        setState(() {});
        if (mounted) {
          FocusScope.of(context).unfocus();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Trailer work saved'),
              backgroundColor: AppColors.primaryGreen,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.pendingRed),
    );
  }

  Future<void> _editWorkDialog(WorkModel work) async {
    if (work.isBilled) {
      _showError('This work is already included in an invoice and cannot be edited directly.');
      return;
    }

    if (work.isImplement) {
      final hrs = (work.durationMinutes ?? 0) ~/ 60;
      final mins = (work.durationMinutes ?? 0) % 60;
      final hrsCtrl = TextEditingController(text: hrs.toString());
      final minsCtrl = TextEditingController(text: mins.toString());

      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Edit ${work.displayWorkName}'),
          content: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: hrsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Hours'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: minsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Mins'),
                ),
              ),
            ],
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
                FocusScope.of(ctx).unfocus();
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (ok == true && mounted) {
        final h = int.tryParse(hrsCtrl.text.trim()) ?? 0;
        final m = int.tryParse(minsCtrl.text.trim()) ?? 0;
        final totalMin = (h * 60) + m;
        if (totalMin > 0 && m >= 0 && m < 60) {
          final newAmount = ((totalMin / 60.0) * work.rateSnapshotPaise).round();
          await context.read<AppProvider>().updateWorkEntry(
                work.copyWith(durationMinutes: totalMin, totalAmountPaise: newAmount),
              );
        }
      }
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        hrsCtrl.dispose();
        minsCtrl.dispose();
      });
    } else {
      final purposeCtrl = TextEditingController(text: work.purpose ?? work.displayWorkName);
      final tripsCtrl = TextEditingController(text: (work.tripCount ?? 1).toString());
      final rateCtrl = TextEditingController(text: (work.rateSnapshotPaise / 100).toString());

      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit Trailer Work'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: purposeCtrl,
                decoration: const InputDecoration(labelText: 'Purpose'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tripsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'No. of Trips'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Price per Trip (₹)'),
              ),
            ],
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
                FocusScope.of(ctx).unfocus();
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (ok == true && mounted) {
        final trips = int.tryParse(tripsCtrl.text.trim()) ?? 0;
        final rate = double.tryParse(rateCtrl.text.trim()) ?? 0;
        if (trips > 0 && rate > 0) {
          final ratePaise = Formatters.rupeesToPaise(rate);
          await context.read<AppProvider>().updateWorkEntry(
                work.copyWith(
                  purpose: purposeCtrl.text.trim(),
                  implementNameSnapshot: purposeCtrl.text.trim(),
                  tripCount: trips,
                  rateSnapshotPaise: ratePaise,
                  totalAmountPaise: trips * ratePaise,
                ),
              );
        }
      }
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        purposeCtrl.dispose();
        tripsCtrl.dispose();
        rateCtrl.dispose();
      });
    }
  }

  Future<void> _deleteWork(WorkModel work) async {
    if (work.isBilled) {
      _showError('Cannot delete work that has already been billed in an invoice.');
      return;
    }
    final ok = await showConfirmationDialog(
      context,
      title: 'Delete Work Entry?',
      message: 'Delete "${work.displayWorkName}" (${Formatters.formatPaise(work.totalAmountPaise)})?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (ok && mounted) {
      await context.read<AppProvider>().deleteWorkEntry(work.id);
    }
  }

  List<WorkModel> _sortedWorks(List<WorkModel> works) {
    final sorted = List<WorkModel>.from(works);
    sorted.sort((a, b) {
      switch (_sortOption) {
        case _WorkSortOption.addedNewest:
          return b.createdAt.compareTo(a.createdAt);
        case _WorkSortOption.addedOldest:
          return a.createdAt.compareTo(b.createdAt);
        case _WorkSortOption.workDateNewest:
          final cmp = b.workDate.compareTo(a.workDate);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case _WorkSortOption.workDateOldest:
          final cmp = a.workDate.compareTo(b.workDate);
          return cmp != 0 ? cmp : a.createdAt.compareTo(b.createdAt);
        case _WorkSortOption.amountHighLow:
          final cmp = b.totalAmountPaise.compareTo(a.totalAmountPaise);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case _WorkSortOption.amountLowHigh:
          final cmp = a.totalAmountPaise.compareTo(b.totalAmountPaise);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case _WorkSortOption.nameAZ:
          final cmp = a.displayWorkName
              .toLowerCase()
              .compareTo(b.displayWorkName.toLowerCase());
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case _WorkSortOption.unbilledFirst:
          final cmp = (a.isBilled ? 1 : 0).compareTo(b.isBilled ? 1 : 0);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case _WorkSortOption.billedFirst:
          final cmp = (b.isBilled ? 1 : 0).compareTo(a.isBilled ? 1 : 0);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
      }
    });
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final implementsList = provider.implementsList;
          if (_selectedImplementId != null &&
              !implementsList.any((i) => i.id == _selectedImplementId)) {
            _selectedImplementId = null;
          }
          final partyWorks = _sortedWorks(provider.worksForParty(widget.party.id));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        s.addWorkTo(widget.party.name),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                    Material(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _isAddWorkOpen = !_isAddWorkOpen),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s.addWorkBtn,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                _isAddWorkOpen
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: AppColors.primaryText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                if (_isAddWorkOpen) ...[
                  // Implements / Trailer Mode Toggle
                  Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          label: s.implementsTitle,
                          isSelected: !_isTrailerMode,
                          onTap: () => setState(() => _isTrailerMode = false),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _ModeTabButton(
                          label: s.trailer,
                          isSelected: _isTrailerMode,
                          onTap: () => setState(() => _isTrailerMode = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Dynamic Form Card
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
                    child: _isTrailerMode
                        ? _buildTrailerForm(provider)
                        : _buildImplementsForm(implementsList, provider),
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                ],
                const SizedBox(height: 6),

                if (partyWorks.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${s.workHistory} (${partyWorks.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                      PopupMenuButton<_WorkSortOption>(
                        initialValue: _sortOption,
                        onSelected: (opt) => setState(() => _sortOption = opt),
                        itemBuilder: (context) => _WorkSortOption.values
                            .map(
                              (opt) => PopupMenuItem<_WorkSortOption>(
                                value: opt,
                                child: Row(
                                  children: [
                                    Icon(
                                      opt == _sortOption
                                          ? Icons.check_rounded
                                          : Icons.sort_rounded,
                                      size: 18,
                                      color: opt == _sortOption
                                          ? AppColors.primaryGreen
                                          : AppColors.secondaryText,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(opt.label),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.sort_rounded,
                                size: 16,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _sortOption.label,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],

                // Party Work History
                if (partyWorks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        s.noWorkRecorded,
                        style: const TextStyle(color: AppColors.secondaryText, fontSize: 14),
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: partyWorks.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final w = partyWorks[index];
                      return InkWell(
                        onTap: () => _editWorkDialog(w),
                        onLongPress: () => _deleteWork(w),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      w.displayWorkName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.primaryText,
                                      ),
                                    ),
                                    if (w.isBilled)
                                      Text(
                                        s.billed,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.primaryGreen,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  w.displayQuantityOrDuration,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.pendingRed,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  Formatters.formatPaise(w.totalAmountPaise),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.earningsGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  Formatters.formatIsoDate(w.workDate, pattern: provider.dateFormat),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ),
                              if (!w.isBilled)
                                PopupMenuButton<String>(
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.more_vert, size: 18, color: AppColors.secondaryText),
                                  onSelected: (val) {
                                    if (val == 'edit') _editWorkDialog(w);
                                    if (val == 'delete') _deleteWork(w);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete', style: TextStyle(color: AppColors.pendingRed)),
                                    ),
                                  ],
                                ),
                            ],
                          ),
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

  Widget _buildImplementsForm(List<ImplementModel> implementsList, AppProvider provider) {
    final selectedImplement = _resolveSelectedImplement(implementsList);
    final calcPaise = _calculatedImplementAmountPaise(selectedImplement);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Work',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedImplementId,
          isExpanded: true,
          decoration: const InputDecoration(hintText: 'Select Work'),
          items: implementsList.map((impl) {
            return DropdownMenuItem<String>(
              value: impl.id,
              child: Text(
                '${impl.name} (${Formatters.formatPaise(impl.hourlyRatePaise)}/hr)',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedImplementId = val),
        ),
        const SizedBox(height: 12),
        const Text(
          'Select Timings',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 58,
                child: TextField(
                  controller: _hoursController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: '00',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const Text('hr  :', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              SizedBox(
                width: 58,
                child: TextField(
                  controller: _minsController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: '00',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const Text('mins', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (calcPaise > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    Formatters.formatPaise(calcPaise),
                    style: const TextStyle(
                      color: AppColors.earningsGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Select Date',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        Formatters.formatDate(_selectedDate, pattern: provider.dateFormat),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      const Icon(Icons.calendar_month_outlined, color: AppColors.primaryGreen),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveWork,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTrailerForm(AppProvider provider) {
    final totalPaise = _calculatedTrailerAmountPaise;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Purpose',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _purposeController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Sand Transport, Cow Dung'),
        ),
        const SizedBox(height: 12),
        const Text(
          'No. of Trips',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _tripsController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'e.g. 5'),
        ),
        const SizedBox(height: 12),
        const Text(
          'Price per Trip',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _tripPriceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'e.g. 500', prefixText: '₹ '),
              ),
            ),
            if (totalPaise > 0) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primaryGreen),
                ),
                child: Text(
                  'Total: ${Formatters.formatPaise(totalPaise)}',
                  style: const TextStyle(
                    color: AppColors.earningsGreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Select Date',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        Formatters.formatDate(_selectedDate, pattern: provider.dateFormat),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      const Icon(Icons.calendar_month_outlined, color: AppColors.primaryGreen),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveWork,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primaryGreen : AppColors.lightGreen,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.primaryText,
            ),
          ),
        ),
      ),
    );
  }
}

