class ImplementModel {
  final String id;
  final String name;
  final int hourlyRatePaise;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const ImplementModel({
    required this.id,
    required this.name,
    required this.hourlyRatePaise,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  double get hourlyRateRupees => hourlyRatePaise / 100.0;

  ImplementModel copyWith({
    String? id,
    String? name,
    int? hourlyRatePaise,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return ImplementModel(
      id: id ?? this.id,
      name: name ?? this.name,
      hourlyRatePaise: hourlyRatePaise ?? this.hourlyRatePaise,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'hourly_rate_paise': hourlyRatePaise,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory ImplementModel.fromMap(Map<String, dynamic> map) => ImplementModel(
        id: map['id'] as String,
        name: map['name'] as String,
        hourlyRatePaise: (map['hourly_rate_paise'] as num).toInt(),
        isActive: (map['is_active'] as num).toInt() == 1,
        createdAt: map['created_at'] as String,
        updatedAt: map['updated_at'] as String,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ImplementModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

