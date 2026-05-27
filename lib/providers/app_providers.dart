import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_goals.dart';
import '../models/food_item.dart';
import '../services/backend_api_service.dart';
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

final backendApiServiceProvider = Provider<BackendApiService>((ref) {
  return BackendApiService();
});

final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

class AuthState {
  const AuthState({
    required this.isInitialized,
    required this.isLoading,
    this.token,
    this.email,
    this.errorMessage,
  });

  final bool isInitialized;
  final bool isLoading;
  final String? token;
  final String? email;
  final String? errorMessage;

  bool get isAuthenticated => (token ?? '').isNotEmpty;

  AuthState copyWith({
    bool? isInitialized,
    bool? isLoading,
    String? token,
    String? email,
    String? errorMessage,
    bool clearToken = false,
    bool clearEmail = false,
    bool clearError = false,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      token: clearToken ? null : (token ?? this.token),
      email: clearEmail ? null : (email ?? this.email),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  static const AuthState initial = AuthState(
    isInitialized: false,
    isLoading: false,
  );
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._ref) : super(AuthState.initial);

  final Ref _ref;

  Future<void> initialize() async {
    final storage = _ref.read(localStorageServiceProvider);
    final token = storage.readAuthToken();
    final email = storage.readAuthEmail();

    state = state.copyWith(
      isInitialized: true,
      token: token,
      email: email,
      clearError: true,
    );
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _ref
          .read(backendApiServiceProvider)
          .login(email: email, password: password);

      await _ref
          .read(localStorageServiceProvider)
          .saveAuthSession(token: response.token, email: response.email);

      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        token: response.token,
        email: response.email,
        clearError: true,
      );
      return true;
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.toString(),
        clearToken: true,
      );
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _ref
          .read(backendApiServiceProvider)
          .register(email: email, password: password);

      await _ref
          .read(localStorageServiceProvider)
          .saveAuthSession(token: response.token, email: response.email);

      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        token: response.token,
        email: response.email,
        clearError: true,
      );
      return true;
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.toString(),
        clearToken: true,
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _ref.read(localStorageServiceProvider).clearAuthSession();
    state = state.copyWith(
      isInitialized: true,
      isLoading: false,
      clearToken: true,
      clearEmail: true,
      clearError: true,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final notifier = AuthNotifier(ref);
  unawaited(notifier.initialize());
  return notifier;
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

    final storage = _ref.read(localStorageServiceProvider);
    final authState = _ref.read(authProvider);

    try {
      if (authState.isAuthenticated) {
        final token = authState.token!;
        final items = await _ref
            .read(backendApiServiceProvider)
            .fetchFoodItemsForDate(authToken: token, date: date);
        await storage.replaceFoodItemsForDate(date, items);
        state = AsyncValue.data(items);
        return;
      }

      final items = storage.getFoodItemsForDate(date);
      state = AsyncValue.data(items);
    } catch (error, stack) {
      final fallback = storage.getFoodItemsForDate(date);
      if (fallback.isNotEmpty) {
        state = AsyncValue.data(fallback);
        return;
      }
      state = AsyncValue.error(error, stack);
    }
  }

  Future<void> addFoodItem(FoodItem foodItem) async {
    final storage = _ref.read(localStorageServiceProvider);
    final authState = _ref.read(authProvider);
    await storage.addFoodItem(foodItem);

    if (authState.isAuthenticated) {
      try {
        await _ref
            .read(backendApiServiceProvider)
            .upsertFoodItem(authToken: authState.token!, item: foodItem);
      } catch (_) {}
    }

    await loadForDate(_ref.read(selectedDateProvider));
  }

  Future<void> deleteFoodItem(String id) async {
    final storage = _ref.read(localStorageServiceProvider);
    final authState = _ref.read(authProvider);
    await storage.deleteFoodItem(id);

    if (authState.isAuthenticated) {
      try {
        await _ref
            .read(backendApiServiceProvider)
            .deleteFoodItem(authToken: authState.token!, id: id);
      } catch (_) {}
    }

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
    final authState = _ref.read(authProvider);

    if (authState.isAuthenticated) {
      try {
        final remoteGoals = await _ref
            .read(backendApiServiceProvider)
            .fetchGoals(authToken: authState.token!);
        if (remoteGoals != null) {
          await storage.saveGoals(remoteGoals);
          state = remoteGoals;
          return;
        }
      } catch (_) {}
    }

    state = storage.readGoals();
  }

  Future<void> save(DailyGoals goals) async {
    final storage = _ref.read(localStorageServiceProvider);
    final authState = _ref.read(authProvider);
    await storage.saveGoals(goals);

    if (authState.isAuthenticated) {
      try {
        await _ref
            .read(backendApiServiceProvider)
            .saveGoals(authToken: authState.token!, goals: goals);
      } catch (_) {}
    }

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
    final authState = _ref.read(authProvider);

    if (authState.isAuthenticated) {
      try {
        final remoteValue = await _ref
            .read(backendApiServiceProvider)
            .fetchWaterForDate(authToken: authState.token!, date: date);
        await storage.saveWaterMlForDate(date, remoteValue);
        state = remoteValue;
        return;
      } catch (_) {}
    }

    state = storage.readWaterMlForDate(date);
  }

  Future<void> add(int value, DateTime date) async {
    final storage = _ref.read(localStorageServiceProvider);
    final authState = _ref.read(authProvider);
    state += value;
    if (state < 0) {
      state = 0;
    }
    await storage.saveWaterMlForDate(date, state);

    if (authState.isAuthenticated) {
      try {
        await _ref.read(backendApiServiceProvider).saveWaterForDate(
          authToken: authState.token!,
          date: date,
          valueMl: state,
        );
      } catch (_) {}
    }
  }

  Future<void> reset(DateTime date) async {
    final storage = _ref.read(localStorageServiceProvider);
    final authState = _ref.read(authProvider);
    state = 0;
    await storage.saveWaterMlForDate(date, 0);

    if (authState.isAuthenticated) {
      try {
        await _ref.read(backendApiServiceProvider).saveWaterForDate(
          authToken: authState.token!,
          date: date,
          valueMl: 0,
        );
      } catch (_) {}
    }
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

final onboardingCompleteProvider = StateProvider<bool>((ref) {
  return ref.read(localStorageServiceProvider).isOnboardingComplete();
});
