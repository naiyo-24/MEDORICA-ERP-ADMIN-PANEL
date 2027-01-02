class MRMonthlyTarget {
  const MRMonthlyTarget({
    required this.id,
    required this.mrId,
    required this.mrName,
    required this.month,
    required this.year,
    required this.totalTarget,
    required this.targetAchieved,
    required this.remainingTarget,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String mrId;
  final String mrName;
  final int month;
  final int year;
  final double totalTarget;
  final double targetAchieved;
  final double remainingTarget;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory MRMonthlyTarget.fromJson(
    Map<String, dynamic> json, {
    String mrName = '',
  }) {
    final opening =
        (json['opening_target_rupees'] as num?)?.toDouble() ?? 0.0;
    final deducted =
        (json['deducted_target_rupees'] as num?)?.toDouble() ?? 0.0;
    final remaining =
        (json['remaining_target_rupees'] as num?)?.toDouble() ?? 0.0;

    return MRMonthlyTarget(
      id: (json['id'] ?? '').toString(),
      mrId: (json['mr_id'] ?? '').toString(),
      mrName: mrName.isNotEmpty
          ? mrName
          : (json['mr_name'] ?? json['mr_id'] ?? '').toString(),
      month: (json['month'] as num?)?.toInt() ?? 1,
      year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
      totalTarget: opening,
      targetAchieved: deducted,
      remainingTarget: remaining,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  MRMonthlyTarget copyWith({
    String? id,
    String? mrId,
    String? mrName,
    int? month,
    int? year,
    double? totalTarget,
    double? targetAchieved,
    double? remainingTarget,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MRMonthlyTarget(
      id: id ?? this.id,
      mrId: mrId ?? this.mrId,
      mrName: mrName ?? this.mrName,
      month: month ?? this.month,
      year: year ?? this.year,
      totalTarget: totalTarget ?? this.totalTarget,
      targetAchieved: targetAchieved ?? this.targetAchieved,
      remainingTarget: remainingTarget ?? this.remainingTarget,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isPastMonth {
    final now = DateTime.now();
    if (year < now.year) {
      return true;
    }
    if (year > now.year) {
      return false;
    }
    return month < now.month;
  }

  bool get isCurrentMonth {
    final now = DateTime.now();
    return year == now.year && month == now.month;
  }

  double get targetMissed => isPastMonth ? remainingTarget : 0;

  double get targetYetLeftToAchieve => remainingTarget;

  double get progress {
    if (totalTarget <= 0) {
      return 0;
    }
    final value = targetAchieved / totalTarget;
    if (value < 0) {
      return 0;
    }
    if (value > 1) {
      return 1;
    }
    return value;
  }
}
