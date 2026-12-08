import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';

class InvoiceItemModel {
  final String id;
  final String invoiceId;
  final String workEntryId;
  final String workNameSnapshot;
  final String workType;
  final int? durationMinutes;
  final int? tripCount;
  final int unitRateSnapshotPaise;
  final int amountPaise;
  final String workDate;

  const InvoiceItemModel({
    required this.id,
    required this.invoiceId,
    required this.workEntryId,
    required this.workNameSnapshot,
    required this.workType,
    this.durationMinutes,
    this.tripCount,
    required this.unitRateSnapshotPaise,
    required this.amountPaise,
    required this.workDate,
  });

  bool get isTrailer => workType == AppConstants.workTypeTrailer;

  String get displayQuantityOrDuration {
    if (isTrailer) {
      final trips = tripCount ?? 0;
      return '$trips ${trips == 1 ? 'Trip' : 'Trips'}';
    }
    return Formatters.formatDurationHHMM(durationMinutes ?? 0);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_id': invoiceId,
        'work_entry_id': workEntryId,
        'work_name_snapshot': workNameSnapshot,
        'work_type': workType,
        'duration_minutes': durationMinutes,
        'trip_count': tripCount,
        'unit_rate_snapshot_paise': unitRateSnapshotPaise,
        'amount_paise': amountPaise,
        'work_date': workDate,
      };

  factory InvoiceItemModel.fromMap(Map<String, dynamic> map) => InvoiceItemModel(
        id: map['id'] as String,
        invoiceId: map['invoice_id'] as String,
        workEntryId: map['work_entry_id'] as String,
        workNameSnapshot: map['work_name_snapshot'] as String,
        workType: map['work_type'] as String,
        durationMinutes: (map['duration_minutes'] as num?)?.toInt(),
        tripCount: (map['trip_count'] as num?)?.toInt(),
        unitRateSnapshotPaise: (map['unit_rate_snapshot_paise'] as num).toInt(),
        amountPaise: (map['amount_paise'] as num).toInt(),
        workDate: map['work_date'] as String,
      );
}

