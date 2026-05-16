import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/daily_goals.dart';
import '../providers/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  late final TextEditingController _waterController;

  @override
  void initState() {
    super.initState();
    final goals = ref.read(goalsProvider);
    _caloriesController = TextEditingController(
      text: goals.calories.toStringAsFixed(0),
    );
    _proteinController = TextEditingController(
      text: goals.protein.toStringAsFixed(0),
    );
    _carbsController = TextEditingController(
      text: goals.carbs.toStringAsFixed(0),
    );
    _fatController = TextEditingController(text: goals.fat.toStringAsFixed(0));
    _waterController = TextEditingController(text: goals.waterMl.toString());
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _waterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Theme',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    segments: const <ButtonSegment<ThemeMode>>[
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: <ThemeMode>{themeMode},
                    onSelectionChanged: (selection) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setMode(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Daily Goals',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _numberField(_caloriesController, 'Calories (kcal)'),
                  const SizedBox(height: 10),
                  _numberField(_proteinController, 'Protein (g)'),
                  const SizedBox(height: 10),
                  _numberField(_carbsController, 'Carbs (g)'),
                  const SizedBox(height: 10),
                  _numberField(_fatController, 'Fat (g)'),
                  const SizedBox(height: 10),
                  _numberField(_waterController, 'Water (ml)'),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
                      final updated = DailyGoals(
                        calories:
                            double.tryParse(_caloriesController.text) ??
                            DailyGoals.defaults.calories,
                        protein:
                            double.tryParse(_proteinController.text) ??
                            DailyGoals.defaults.protein,
                        carbs:
                            double.tryParse(_carbsController.text) ??
                            DailyGoals.defaults.carbs,
                        fat:
                            double.tryParse(_fatController.text) ??
                            DailyGoals.defaults.fat,
                        waterMl:
                            int.tryParse(_waterController.text) ??
                            DailyGoals.defaults.waterMl,
                      );

                      await ref.read(goalsProvider.notifier).save(updated);
                      if (!mounted) {
                        return;
                      }
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(content: Text('Goals saved')),
                      );
                    },
                    child: const Text('Save Goals'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Account',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(authState.email ?? 'Signed in'),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(authProvider.notifier).logout();
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Log out'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    );
  }
}
