import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_goals.dart';
import '../models/food_item.dart';
import '../services/local_storage_service.dart';
import '../services/open_food_facts_service.dart';
import '../utils/mock_data.dart';

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  throw UnimplementedError(
    'Override localStorageServiceProvider in ProviderScope.',
  );
});

final openFoodFactsServiceProvider = Provider<OpenFoodFactsService>((ref) {
  return OpenFoodFactsService();
});

final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system);

  void setMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((
  ref,
) {
  return ThemeModeNotifier();
});

class DailyLogNotifier extends StateNotifier<AsyncValue<List<FoodItem>>> {
  DailyLogNotifier(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;

  Future<void> loadForDate(DateTime date) async {
    state = const AsyncValue.loading();
    try {
      final storage = _ref.read(localStorageServiceProvider);
      final items = storage.getFoodItemsForDate(date);
      state = AsyncValue.data(items);
    } catch (error, stack) {
      state = AsyncValue.error(error, stack);
    }
  }

  Future<void> addFoodItem(FoodItem foodItem) async {
    final storage = _ref.read(localStorageServiceProvider);
    await storage.addFoodItem(foodItem);
    await loadForDate(_ref.read(selectedDateProvider));
  }

  Future<void> deleteFoodItem(String id) async {
    final storage = _ref.read(localStorageServiceProvider);
    await storage.deleteFoodItem(id);
    await loadForDate(_ref.read(selectedDateProvider));
  }

  Future<void> seedMockDataIfEmpty() async {
    final selectedDate = _ref.read(selectedDateProvider);
    final storage = _ref.read(localStorageServiceProvider);
    final items = storage.getFoodItemsForDate(selectedDate);
    if (items.isNotEmpty) {
      return;
    }
    for (final item in mockFoods) {
      await storage.addFoodItem(
        item.copyWith(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          timestamp: DateTime.now(),
        ),
      );
    }
    await loadForDate(selectedDate);
  }
}

final dailyLogProvider =
    StateNotifierProvider<DailyLogNotifier, AsyncValue<List<FoodItem>>>((ref) {
      return DailyLogNotifier(ref);
    });

final productLookupProvider = FutureProvider.family
    .autoDispose<FoodItem, String>((ref, barcode) async {
      final api = ref.read(openFoodFactsServiceProvider);
      final storage = ref.read(localStorageServiceProvider);

      try {
        final product = await api.fetchProductByBarcode(barcode);
        await storage.cacheProduct(product);
        return product;
      } on ProductLookupException {
        final cached = storage.getCachedProduct(barcode);
        if (cached != null) {
          return cached;
        }
        rethrow;
      }
    });

class GoalsNotifier extends StateNotifier<DailyGoals> {
  GoalsNotifier(this._ref) : super(DailyGoals.defaults);

  final Ref _ref;

  Future<void> load() async {
    final storage = _ref.read(localStorageServiceProvider);
    state = storage.readGoals();
  }

  Future<void> save(DailyGoals goals) async {
    final storage = _ref.read(localStorageServiceProvider);
    await storage.saveGoals(goals);
    state = goals;
  }
}

final goalsProvider = StateNotifierProvider<GoalsNotifier, DailyGoals>((ref) {
  return GoalsNotifier(ref);
});

class WaterIntakeNotifier extends StateNotifier<int> {
  WaterIntakeNotifier(this._ref) : super(0);

  final Ref _ref;

  Future<void> load(DateTime date) async {
    final storage = _ref.read(localStorageServiceProvider);
    state = storage.readWaterMlForDate(date);
  }

  Future<void> add(int value, DateTime date) async {
    final storage = _ref.read(localStorageServiceProvider);
    state += value;
    await storage.saveWaterMlForDate(date, state);
  }

  Future<void> reset(DateTime date) async {
    final storage = _ref.read(localStorageServiceProvider);
    state = 0;
    await storage.saveWaterMlForDate(date, 0);
  }
}

final waterIntakeProvider = StateNotifierProvider<WaterIntakeNotifier, int>((
  ref,
) {
  return WaterIntakeNotifier(ref);
});

final weeklyItemsProvider = FutureProvider.autoDispose<List<FoodItem>>((
  ref,
) async {
  final selectedDate = ref.watch(selectedDateProvider);
  final weekStart = selectedDate.subtract(
    Duration(days: selectedDate.weekday - 1),
  );
  final weekEnd = weekStart.add(const Duration(days: 6));

  return ref
      .read(localStorageServiceProvider)
      .getFoodItemsInRange(weekStart, weekEnd);
});
