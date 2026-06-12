class BodyWeight {
  final String id;
  final String userId;
  final double weight;
  final DateTime date;
  final String? notes;
  final bool isSynced;

  const BodyWeight({
    required this.id,
    required this.userId,
    required this.weight,
    required this.date,
    this.notes,
    this.isSynced = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'weight': weight,
      'date': date.toIso8601String(),
      'notes': notes,
      'isSynced': isSynced ? 1 : 0,
    };
  }

  factory BodyWeight.fromMap(Map<String, dynamic> map) {
    return BodyWeight(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      weight: (map['weight'] as num?)?.toDouble() ?? 0,
      date:
      DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      notes: map['notes'] as String?,
      isSynced: map['isSynced'] == 1,
    );
  }

  BodyWeight copyWith({
    double? weight,
    String? notes,
    bool? isSynced,
  }) {
    return BodyWeight(
      id: id,
      userId: userId,
      weight: weight ?? this.weight,
      date: date,
      notes: notes ?? this.notes,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}