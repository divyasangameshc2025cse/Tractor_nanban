class PaymentModel {
  final String id;
  final String invoiceId;
  final String partyId;
  final int amountPaise;
  final String paymentMethod; // 'Cash' | 'GPay'
  final String paymentDate;
  final String? notes;
  final String? tallyBatchId;
  final String createdAt;

  const PaymentModel({
    required this.id,
    required this.invoiceId,
    required this.partyId,
    required this.amountPaise,
    required this.paymentMethod,
    required this.paymentDate,
    this.notes,
    this.tallyBatchId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_id': invoiceId,
        'party_id': partyId,
        'amount_paise': amountPaise,
        'payment_method': paymentMethod,
        'payment_date': paymentDate,
        'notes': notes,
        'tally_batch_id': tallyBatchId,
        'created_at': createdAt,
      };

  factory PaymentModel.fromMap(Map<String, dynamic> map) => PaymentModel(
        id: map['id'] as String,
        invoiceId: map['invoice_id'] as String,
        partyId: map['party_id'] as String,
        amountPaise: (map['amount_paise'] as num).toInt(),
        paymentMethod: map['payment_method'] as String,
        paymentDate: map['payment_date'] as String,
        notes: map['notes'] as String?,
        tallyBatchId: map['tally_batch_id'] as String?,
        createdAt: map['created_at'] as String,
      );
}

