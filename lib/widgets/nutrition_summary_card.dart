import 'package:flutter/material.dart';

import '../models/daily_goals.dart';
import '../models/nutrition_totals.dart';
import '../utils/nutrition_utils.dart';
import 'macro_progress_indicator.dart';

class NutritionSummaryCard extends StatelessWidget {
  const NutritionSummaryCard({
    super.key,
    required this.totals,
    required this.goals,
  });

  final NutritionTotals totals;
  final DailyGoals goals;

  @override
  Widget build(BuildContext context) {
    final caloriesRatio = NutritionUtils.ratio(totals.calories, goals.calories);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Today\'s Nutrition',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${totals.calories.toStringAsFixed(0)} kcal',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text('of ${goals.calories.toStringAsFixed(0)} kcal goal'),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 10,
                          value: caloriesRatio,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                MacroProgressIndicator(
                  label: 'Protein',
                  current: totals.protein,
                  target: goals.protein,
                  color: Colors.blue,
                ),
                MacroProgressIndicator(
                  label: 'Carbs',
                  current: totals.carbs,
                  target: goals.carbs,
                  color: Colors.orange,
                ),
                MacroProgressIndicator(
                  label: 'Fat',
                  current: totals.fat,
                  target: goals.fat,
                  color: Colors.pink,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
