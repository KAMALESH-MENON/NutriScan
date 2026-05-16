import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../utils/date_utils.dart';
import '../utils/nutrition_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/nutrition_summary_card.dart';
import '../widgets/skeleton_loader.dart';
import 'scanner_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final date = ref.read(selectedDateProvider);
    await ref.read(goalsProvider.notifier).load();
    await ref.read(waterIntakeProvider.notifier).load(date);
    await ref.read(dailyLogProvider.notifier).loadForDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final logState = ref.watch(dailyLogProvider);
    final goals = ref.watch(goalsProvider);
    final waterMl = ref.watch(waterIntakeProvider);
    final selectedDate = ref.watch(selectedDateProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('NutriScan'),
            Text(
              DateUtilsX.prettyDay(selectedDate),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'scan_fab',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ScannerScreen()),
          );
        },
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Scan Product'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: logState.when(
          data: (items) {
            final totals = NutritionUtils.totalsFromItems(items);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: <Widget>[
                NutritionSummaryCard(totals: totals, goals: goals),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.water_drop_outlined),
                    title: const Text('Water Intake'),
                    subtitle: Text('$waterMl / ${goals.waterMl} ml'),
                    trailing: Wrap(
                      spacing: 8,
                      children: <Widget>[
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: waterMl <= 0
                              ? null
                              : () => ref
                                    .read(waterIntakeProvider.notifier)
                                    .add(-250, selectedDate),
                        ),
                        FilledButton.tonal(
                          onPressed: () => ref
                              .read(waterIntakeProvider.notifier)
                              .add(250, selectedDate),
                          child: const Text('+250ml'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  EmptyState(
                    title: 'No meals logged yet',
                    subtitle:
                        'Start scanning products to build your nutrition history.',
                    actionLabel: 'Load sample data',
                    onAction: () => ref
                        .read(dailyLogProvider.notifier)
                        .seedMockDataIfEmpty(),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Daily Insights',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          Text(_insightText(totals.calories, goals.calories)),
                          const SizedBox(height: 10),
                          Text(
                            'AI nutrition suggestions',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Placeholder: soon this card will suggest meal balancing based on your intake trends.',
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
          loading: () => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: const <Widget>[
              SkeletonLoader(height: 240),
              SizedBox(height: 12),
              SkeletonLoader(height: 80),
              SizedBox(height: 12),
              SkeletonLoader(height: 150),
            ],
          ),
          error: (error, _) =>
              ErrorState(message: error.toString(), onRetry: _load),
        ),
      ),
    );
  }

  String _insightText(double calories, double goal) {
    if (goal <= 0) {
      return 'Set a calorie goal to unlock personalized insights.';
    }
    final ratio = calories / goal;
    if (ratio < 0.5) {
      return 'You are below half of your goal. Plan a balanced meal with protein and complex carbs.';
    }
    if (ratio <= 1.0) {
      return 'Great pacing today. Keep your macros balanced through the next meal.';
    }
    return 'You are above your calorie goal. Consider lighter options for the rest of the day.';
  }
}
