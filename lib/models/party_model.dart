class PartyModel {
  final String id;
  final String name;
  final String reference;
  final String? phone;
  final String? notes;
  final bool isArchived;
  final String createdAt;
  final String updatedAt;

  const PartyModel({
    required this.id,
    required this.name,
    this.reference = '',
    this.phone,
    this.notes,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  String get displayName => reference.trim().isEmpty ? name : '$name ${reference.trim()}';
  String get displayWithParens => reference.trim().isEmpty ? name : '$name (${reference.trim()})';

  PartyModel copyWith({
    String? id,
    String? name,
    String? reference,
    String? phone,
    String? notes,
    bool? isArchived,
    String? createdAt,
    String? updatedAt,
  }) {
    return PartyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      reference: reference ?? this.reference,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'reference': reference,
        'phone': phone,
        'notes': notes,
        'is_archived': isArchived ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory PartyModel.fromMap(Map<String, dynamic> map) => PartyModel(
        id: map['id'] as String,
        name: map['name'] as String,
        reference: (map['reference'] as String?) ?? '',
        phone: map['phone'] as String?,
        notes: map['notes'] as String?,
        isArchived: ((map['is_archived'] as num?) ?? 0).toInt() == 1,
        createdAt: map['created_at'] as String,
        updatedAt: map['updated_at'] as String,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PartyModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

