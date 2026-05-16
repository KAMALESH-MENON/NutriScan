import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nutriscan/main.dart';
import 'package:nutriscan/models/daily_goals.dart';
import 'package:nutriscan/models/food_item.dart';
import 'package:nutriscan/providers/app_providers.dart';
import 'package:nutriscan/services/local_storage_service.dart';

class _FakeLocalStorageService extends LocalStorageService {
  @override
  Future<void> init() async {}

  @override
  DailyGoals readGoals() => DailyGoals.defaults;

  @override
  int readWaterMlForDate(DateTime date) => 0;

  @override
  List<FoodItem> getFoodItemsForDate(DateTime date) => <FoodItem>[];
}

void main() {
  testWidgets('NutriScan shell renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          localStorageServiceProvider.overrideWithValue(
            _FakeLocalStorageService(),
          ),
        ],
        child: const NutriScanApp(),
      ),
    );

    await tester.pump();
    expect(find.text('NutriScan'), findsOneWidget);
  });
}
