import 'package:hive_flutter/hive_flutter.dart';

import '../models/daily_goals.dart';
import '../models/food_item.dart';

class LocalStorageService {
  static const String foodLogBoxName = 'food_log_box';
  static const String cacheBoxName = 'product_cache_box';
  static const String appSettingsBoxName = 'app_settings_box';

  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(FoodItemAdapter());
    }
    await Future.wait(<Future<void>>[
      Hive.openBox<FoodItem>(foodLogBoxName),
      Hive.openBox<Map>(cacheBoxName),
      Hive.openBox(appSettingsBoxName),
    ]);
  }

  Box<FoodItem> get foodLogBox => Hive.box<FoodItem>(foodLogBoxName);

  Box<Map> get productCacheBox => Hive.box<Map>(cacheBoxName);

  Box get appSettingsBox => Hive.box(appSettingsBoxName);

  Future<void> cacheProduct(FoodItem foodItem) async {
    await productCacheBox.put(foodItem.barcode, foodItem.toJson());
  }

  FoodItem? getCachedProduct(String barcode) {
    final cached = productCacheBox.get(barcode);
    if (cached == null) {
      return null;
    }
    return FoodItem.fromJson(cached.cast<String, dynamic>());
  }

  Future<void> addFoodItem(FoodItem foodItem) async {
    await foodLogBox.put(foodItem.id, foodItem);
  }

  Future<void> deleteFoodItem(String id) async {
    await foodLogBox.delete(id);
  }

  List<FoodItem> getFoodItemsForDate(DateTime date) {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    return foodLogBox.values
        .where(
          (item) =>
              item.timestamp.isAfter(
                dayStart.subtract(const Duration(milliseconds: 1)),
              ) &&
              item.timestamp.isBefore(dayEnd),
        )
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  List<FoodItem> getFoodItemsInRange(DateTime start, DateTime end) {
    return foodLogBox.values
        .where(
          (item) =>
              item.timestamp.isAfter(
                start.subtract(const Duration(milliseconds: 1)),
              ) &&
              item.timestamp.isBefore(end.add(const Duration(days: 1))),
        )
        .toList();
  }

  DailyGoals readGoals() {
    final raw = appSettingsBox.get('goals');
    if (raw is Map) {
      return DailyGoals.fromJson(raw);
    }
    return DailyGoals.defaults;
  }

  Future<void> saveGoals(DailyGoals goals) async {
    await appSettingsBox.put('goals', goals.toJson());
  }

  int readWaterMlForDate(DateTime date) {
    final key = 'water_${date.toIso8601String().split('T').first}';
    return (appSettingsBox.get(key) as num?)?.toInt() ?? 0;
  }

  Future<void> saveWaterMlForDate(DateTime date, int value) async {
    final key = 'water_${date.toIso8601String().split('T').first}';
    await appSettingsBox.put(key, value);
  }
}
