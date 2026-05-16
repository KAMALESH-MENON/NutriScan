import '../models/food_item.dart';

final List<FoodItem> mockFoods = <FoodItem>[
  FoodItem(
    id: 'mock_1',
    barcode: '1234567890123',
    name: 'Greek Yogurt',
    calories: 120,
    protein: 11,
    carbs: 5,
    fat: 4,
    quantity: 1,
    imageUrl: '',
    timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    brand: 'NutriFarm',
    servingSize: '1 cup',
  ),
  FoodItem(
    id: 'mock_2',
    barcode: '9876543210987',
    name: 'Whole Wheat Bread',
    calories: 80,
    protein: 4,
    carbs: 14,
    fat: 1,
    quantity: 2,
    imageUrl: '',
    timestamp: DateTime.now().subtract(const Duration(hours: 4)),
    brand: 'Daily Grain',
    servingSize: '1 slice',
  ),
];
