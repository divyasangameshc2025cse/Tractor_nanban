import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';

class WorkModel {
  final String id;
  final String partyId;
  final String workType; // 'implement' | 'trailer'
  final String? implementId;
  final String implementNameSnapshot;
  final String? purpose;
  final int? durationMinutes;
  final int? tripCount;
  final int rateSnapshotPaise;
  final int totalAmountPaise;
  final String workDate; // ISO YYYY-MM-DD
  final String? invoiceId;
  final String createdAt;
  final String updatedAt;

  const WorkModel({
    required this.id,
    required this.partyId,
    required this.workType,
    this.implementId,
    required this.implementNameSnapshot,
    this.purpose,
    this.durationMinutes,
    this.tripCount,
    required this.rateSnapshotPaise,
    required this.totalAmountPaise,
    required this.workDate,
    this.invoiceId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isImplement => workType == AppConstants.workTypeImplement;
  bool get isTrailer => workType == AppConstants.workTypeTrailer;
  bool get isBilled => invoiceId != null && invoiceId!.isNotEmpty;

  String get displayWorkName =>
      isTrailer ? ((purpose != null && purpose!.trim().isNotEmpty) ? purpose!.trim() : 'Trailer') : implementNameSnapshot;

  String get displayQuantityOrDuration {
    if (isTrailer) {
      final trips = tripCount ?? 0;
      return '$trips';
    }
    return Formatters.formatDurationHHMM(durationMinutes ?? 0);
  }

  String get displayQuantityForInvoice {
    if (isTrailer) {
      final trips = tripCount ?? 0;
      return '$trips ${trips == 1 ? 'Trip' : 'Trips'}';
    }
    return Formatters.formatDurationHHMM(durationMinutes ?? 0);
  }

  WorkModel copyWith({
    String? id,
    String? partyId,
    String? workType,
    String? implementId,
    String? implementNameSnapshot,
    String? purpose,
    int? durationMinutes,
    int? tripCount,
    int? rateSnapshotPaise,
    int? totalAmountPaise,
    String? workDate,
    String? invoiceId,
    bool clearInvoiceId = false,
    String? createdAt,
    String? updatedAt,
  }) {
    return WorkModel(
      id: id ?? this.id,
      partyId: partyId ?? this.partyId,
      workType: workType ?? this.workType,
      implementId: implementId ?? this.implementId,
      implementNameSnapshot: implementNameSnapshot ?? this.implementNameSnapshot,
      purpose: purpose ?? this.purpose,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      tripCount: tripCount ?? this.tripCount,
      rateSnapshotPaise: rateSnapshotPaise ?? this.rateSnapshotPaise,
      totalAmountPaise: totalAmountPaise ?? this.totalAmountPaise,
      workDate: workDate ?? this.workDate,
      invoiceId: clearInvoiceId ? null : (invoiceId ?? this.invoiceId),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'party_id': partyId,
        'work_type': workType,
        'implement_id': implementId,
        'implement_name_snapshot': implementNameSnapshot,
        'purpose': purpose,
        'duration_minutes': durationMinutes,
        'trip_count': tripCount,
        'rate_snapshot_paise': rateSnapshotPaise,
        'total_amount_paise': totalAmountPaise,
        'work_date': workDate,
        'invoice_id': invoiceId,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory WorkModel.fromMap(Map<String, dynamic> map) => WorkModel(
        id: map['id'] as String,
        partyId: map['party_id'] as String,
        workType: map['work_type'] as String,
        implementId: map['implement_id'] as String?,
        implementNameSnapshot: map['implement_name_snapshot'] as String,
        purpose: map['purpose'] as String?,
        durationMinutes: (map['duration_minutes'] as num?)?.toInt(),
        tripCount: (map['trip_count'] as num?)?.toInt(),
        rateSnapshotPaise: (map['rate_snapshot_paise'] as num).toInt(),
        totalAmountPaise: (map['total_amount_paise'] as num).toInt(),
        workDate: map['work_date'] as String,
        invoiceId: map['invoice_id'] as String?,
        createdAt: map['created_at'] as String,
        updatedAt: map['updated_at'] as String,
      );
}

