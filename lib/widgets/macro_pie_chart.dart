import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/nutrition_totals.dart';

class MacroPieChart extends StatelessWidget {
  const MacroPieChart({super.key, required this.totals});

  final NutritionTotals totals;

  @override
  Widget build(BuildContext context) {
    final totalMacros = totals.protein + totals.carbs + totals.fat;
    if (totalMacros <= 0) {
      return const Center(child: Text('No macro data yet'));
    }

    return SizedBox(
      height: 220,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 48,
          sections: <PieChartSectionData>[
            PieChartSectionData(
              color: Colors.blue,
              value: totals.protein,
              title: 'Protein',
              radius: 48,
            ),
            PieChartSectionData(
              color: Colors.orange,
              value: totals.carbs,
              title: 'Carbs',
              radius: 48,
            ),
            PieChartSectionData(
              color: Colors.pink,
              value: totals.fat,
              title: 'Fat',
              radius: 48,
            ),
          ],
        ),
      ),
    );
  }
}
