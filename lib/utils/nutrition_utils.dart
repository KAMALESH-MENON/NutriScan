import '../models/food_item.dart';
import '../models/nutrition_totals.dart';

class NutritionUtils {
  static NutritionTotals totalsFromItems(List<FoodItem> items) {
    return items.fold<NutritionTotals>(
      NutritionTotals.zero,
      (sum, item) => sum + _totalsForItem(item),
    );
  }

  static NutritionTotals _totalsForItem(FoodItem item) {
    return NutritionTotals(
      calories: item.calories * item.quantity,
      protein: item.protein * item.quantity,
      carbs: item.carbs * item.quantity,
      fat: item.fat * item.quantity,
    );
  }

  static double ratio(double current, double target) {
    if (target <= 0) {
      return 0;
    }
    return (current / target).clamp(0, 1).toDouble();
  }
}
