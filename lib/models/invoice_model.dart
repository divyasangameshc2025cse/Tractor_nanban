class InvoiceModel {
  final String id;
  final String invoiceNumber;
  final String partyId;
  final String partyNameSnapshot;
  final String partyReferenceSnapshot;
  final String invoiceDate;
  final int discountAmountPaise;
  final int totalAmountPaise;
  final String createdAt;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.partyId,
    required this.partyNameSnapshot,
    this.partyReferenceSnapshot = '',
    required this.invoiceDate,
    this.discountAmountPaise = 0,
    required this.totalAmountPaise,
    required this.createdAt,
  });

  int get subtotalPaise => totalAmountPaise + discountAmountPaise;

  String get partyDisplayWithParens => partyReferenceSnapshot.trim().isEmpty
      ? partyNameSnapshot
      : '$partyNameSnapshot (${partyReferenceSnapshot.trim()})';

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_number': invoiceNumber,
        'party_id': partyId,
        'party_name_snapshot': partyNameSnapshot,
        'party_reference_snapshot': partyReferenceSnapshot,
        'invoice_date': invoiceDate,
        'discount_amount_paise': discountAmountPaise,
        'total_amount_paise': totalAmountPaise,
        'created_at': createdAt,
      };

  factory InvoiceModel.fromMap(Map<String, dynamic> map) => InvoiceModel(
        id: map['id'] as String,
        invoiceNumber: map['invoice_number'] as String,
        partyId: map['party_id'] as String,
        partyNameSnapshot: map['party_name_snapshot'] as String,
        partyReferenceSnapshot: (map['party_reference_snapshot'] as String?) ?? '',
        invoiceDate: map['invoice_date'] as String,
        discountAmountPaise: ((map['discount_amount_paise'] as num?) ?? 0).toInt(),
        totalAmountPaise: (map['total_amount_paise'] as num).toInt(),
        createdAt: map['created_at'] as String,
      );
}

