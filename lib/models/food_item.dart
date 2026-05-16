import 'package:hive_flutter/hive_flutter.dart';

part 'food_item.g.dart';

@HiveType(typeId: 1)
class FoodItem {
  const FoodItem({
    required this.id,
    required this.barcode,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.quantity,
    required this.imageUrl,
    required this.timestamp,
    this.brand,
    this.servingSize,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String barcode;

  @HiveField(2)
  final String name;

  @HiveField(3)
  final double calories;

  @HiveField(4)
  final double protein;

  @HiveField(5)
  final double carbs;

  @HiveField(6)
  final double fat;

  @HiveField(7)
  final int quantity;

  @HiveField(8)
  final String imageUrl;

  @HiveField(9)
  final DateTime timestamp;

  @HiveField(10)
  final String? brand;

  @HiveField(11)
  final String? servingSize;

  FoodItem copyWith({
    String? id,
    String? barcode,
    String? name,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    int? quantity,
    String? imageUrl,
    DateTime? timestamp,
    String? brand,
    String? servingSize,
  }) {
    return FoodItem(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl ?? this.imageUrl,
      timestamp: timestamp ?? this.timestamp,
      brand: brand ?? this.brand,
      servingSize: servingSize ?? this.servingSize,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'barcode': barcode,
      'name': name,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'quantity': quantity,
      'imageUrl': imageUrl,
      'timestamp': timestamp.toIso8601String(),
      'brand': brand,
      'servingSize': servingSize,
    };
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'] as String? ?? '',
      barcode: json['barcode'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown Product',
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      imageUrl: json['imageUrl'] as String? ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      brand: json['brand'] as String?,
      servingSize: json['servingSize'] as String?,
    );
  }
}
