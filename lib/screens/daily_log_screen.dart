import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../utils/date_utils.dart';
import '../utils/nutrition_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/food_log_card.dart';

class DailyLogScreen extends ConsumerStatefulWidget {
  const DailyLogScreen({super.key});

  @override
  ConsumerState<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends ConsumerState<DailyLogScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_refresh);
  }

  Future<void> _refresh() async {
    await ref
        .read(dailyLogProvider.notifier)
        .loadForDate(ref.read(selectedDateProvider));
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final logState = ref.watch(dailyLogProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Log'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
                initialDate: selectedDate,
              );
              if (picked == null) {
                return;
              }
              ref.read(selectedDateProvider.notifier).state = DateTime(
                picked.year,
                picked.month,
                picked.day,
              );
              await _refresh();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: logState.when(
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: <Widget>[
                  const SizedBox(height: 80),
                  EmptyState(
                    title: 'No meals for ${DateUtilsX.prettyDay(selectedDate)}',
                    subtitle: 'Scan a product to start your log.',
                  ),
                ],
              );
            }

            final totals = NutritionUtils.totalsFromItems(items);
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              itemCount: items.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      child: ListTile(
                        title: Text(DateUtilsX.prettyDay(selectedDate)),
                        subtitle: Text(
                          '${totals.calories.toStringAsFixed(0)} kcal • '
                          'P ${totals.protein.toStringAsFixed(0)}g • '
                          'C ${totals.carbs.toStringAsFixed(0)}g • '
                          'F ${totals.fat.toStringAsFixed(0)}g',
                        ),
                      ),
                    ),
                  );
                }

                final item = items[index - 1];
                return Dismissible(
                  key: ValueKey<String>(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete_outline),
                  ),
                  onDismissed: (_) async {
                    await ref
                        .read(dailyLogProvider.notifier)
                        .deleteFoodItem(item.id);
                  },
                  child: FoodLogCard(item: item),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              ErrorState(message: error.toString(), onRetry: _refresh),
        ),
      ),
    );
  }
}
