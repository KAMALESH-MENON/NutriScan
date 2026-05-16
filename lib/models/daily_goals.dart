class DailyGoals {
  const DailyGoals({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.waterMl,
  });

  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final int waterMl;

  static const DailyGoals defaults = DailyGoals(
    calories: 2200,
    protein: 140,
    carbs: 260,
    fat: 70,
    waterMl: 2500,
  );

  DailyGoals copyWith({
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    int? waterMl,
  }) {
    return DailyGoals(
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      waterMl: waterMl ?? this.waterMl,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'waterMl': waterMl,
  };

  factory DailyGoals.fromJson(Map<dynamic, dynamic> json) {
    return DailyGoals(
      calories: (json['calories'] as num?)?.toDouble() ?? defaults.calories,
      protein: (json['protein'] as num?)?.toDouble() ?? defaults.protein,
      carbs: (json['carbs'] as num?)?.toDouble() ?? defaults.carbs,
      fat: (json['fat'] as num?)?.toDouble() ?? defaults.fat,
      waterMl: (json['waterMl'] as num?)?.toInt() ?? defaults.waterMl,
    );
  }
}
