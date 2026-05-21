import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../utils/app_theme.dart';

enum _UserGoal { weightLoss, buildMuscle, trackHabits }

enum _ActivityLevel { sedentary, light, moderate, active, veryActive }

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  _UserGoal? _selectedGoal;
  final Set<String> _dietaryRestrictions = <String>{};
  _ActivityLevel _activityLevel = _ActivityLevel.moderate;

  static const List<String> _restrictions = <String>[
    'Vegetarian',
    'Vegan',
    'Gluten-Free',
    'Dairy-Free',
    'Keto',
    'Halal',
    'No Restrictions',
  ];

  static const Map<_ActivityLevel, String> _activityLabels =
      <_ActivityLevel, String>{
        _ActivityLevel.sedentary: 'Sedentary – little or no exercise',
        _ActivityLevel.light: 'Light – 1–3 days/week',
        _ActivityLevel.moderate: 'Moderate – 3–5 days/week',
        _ActivityLevel.active: 'Active – 6–7 days/week',
        _ActivityLevel.veryActive: 'Very Active – athlete/physical job',
      };

  Future<void> _complete() async {
    final storage = ref.read(localStorageServiceProvider);
    await storage.setOnboardingComplete();
    ref.read(onboardingCompleteProvider.notifier).state = true;
  }

  bool _canAdvance() {
    if (_step == 0) return _selectedGoal != null;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildLogo(context),
                const SizedBox(height: 32),
                _StepIndicator(currentStep: _step, totalSteps: 3),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.04, 0),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _buildStep(context),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _canAdvance()
                            ? () {
                                if (_step < 2) {
                                  setState(() => _step++);
                                } else {
                                  _complete();
                                }
                              }
                            : null,
                        child: Text(_step < 2 ? 'Continue' : 'Get Started'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.sagePrimary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 10),
        Text(
          'NutriScan',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
                letterSpacing: -0.5,
              ),
        ),
      ],
    );
  }

  Widget _buildStep(BuildContext context) {
    switch (_step) {
      case 0:
        return _GoalStep(
          key: const ValueKey<int>(0),
          selected: _selectedGoal,
          onSelect: (g) => setState(() => _selectedGoal = g),
        );
      case 1:
        return _DietaryStep(
          key: const ValueKey<int>(1),
          selected: _dietaryRestrictions,
          restrictions: _restrictions,
          onToggle: (r) => setState(() {
            if (_dietaryRestrictions.contains(r)) {
              _dietaryRestrictions.remove(r);
            } else {
              _dietaryRestrictions.add(r);
            }
          }),
        );
      case 2:
        return _ActivityStep(
          key: const ValueKey<int>(2),
          selected: _activityLevel,
          labels: _activityLabels,
          onSelect: (a) => setState(() => _activityLevel = a),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(totalSteps, (i) {
        final active = i <= currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 4,
          width: active ? 40 : 20,
          decoration: BoxDecoration(
            color: active ? AppTheme.sagePrimary : AppTheme.borderSubtle,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}

// ── Step 1: Goal selector ─────────────────────────────────────────────────────

class _GoalStep extends StatelessWidget {
  const _GoalStep({super.key, required this.selected, required this.onSelect});

  final _UserGoal? selected;
  final ValueChanged<_UserGoal> onSelect;

  static const List<
    ({_UserGoal goal, IconData icon, String label, String desc})
  > _goals = <({_UserGoal goal, IconData icon, String label, String desc})>[
    (
      goal: _UserGoal.weightLoss,
      icon: Icons.monitor_weight_outlined,
      label: 'Weight Loss',
      desc: 'Manage calories & build healthy habits',
    ),
    (
      goal: _UserGoal.buildMuscle,
      icon: Icons.fitness_center_outlined,
      label: 'Build Muscle',
      desc: 'Track protein & optimise performance',
    ),
    (
      goal: _UserGoal.trackHabits,
      icon: Icons.bar_chart_outlined,
      label: 'Track Habits',
      desc: 'Visualise patterns & stay consistent',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          "What's your goal?",
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          "We'll personalise your experience based on this.",
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 24),
        ..._goals.map(
          (g) => _GoalCard(
            icon: g.icon,
            label: g.label,
            desc: g.desc,
            isSelected: selected == g.goal,
            onTap: () => onSelect(g.goal),
          ),
        ),
      ],
    );
  }
}

class _GoalCard extends StatefulWidget {
  const _GoalCard({
    required this.icon,
    required this.label,
    required this.desc,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String desc;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? AppTheme.mintLight
                : _hovered
                ? const Color(0xFFF8FBFA)
                : AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(
              color: widget.isSelected
                  ? AppTheme.sagePrimary
                  : AppTheme.borderSubtle,
              width: widget.isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: widget.isSelected
                      ? AppTheme.sagePrimary
                      : AppTheme.bgPage,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.isSelected ? Colors.white : AppTheme.textMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: widget.isSelected
                                ? AppTheme.sagePrimary
                                : AppTheme.textDark,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.desc,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textMuted,
                          ),
                    ),
                  ],
                ),
              ),
              if (widget.isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppTheme.sagePrimary,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Step 2: Dietary restrictions ──────────────────────────────────────────────

class _DietaryStep extends StatelessWidget {
  const _DietaryStep({
    super.key,
    required this.selected,
    required this.restrictions,
    required this.onToggle,
  });

  final Set<String> selected;
  final List<String> restrictions;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Dietary Restrictions',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Select all that apply to you.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: restrictions.map((r) {
            final isSelected = selected.contains(r);
            return FilterChip(
              label: Text(r),
              selected: isSelected,
              onSelected: (_) => onToggle(r),
              backgroundColor: AppTheme.cardWhite,
              selectedColor: AppTheme.mintLight,
              checkmarkColor: AppTheme.sagePrimary,
              side: BorderSide(
                color: isSelected ? AppTheme.sagePrimary : AppTheme.borderSubtle,
              ),
              labelStyle: TextStyle(
                color: isSelected ? AppTheme.sagePrimary : AppTheme.textDark,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ── Step 3: Activity level ────────────────────────────────────────────────────

class _ActivityStep extends StatelessWidget {
  const _ActivityStep({
    super.key,
    required this.selected,
    required this.labels,
    required this.onSelect,
  });

  final _ActivityLevel selected;
  final Map<_ActivityLevel, String> labels;
  final ValueChanged<_ActivityLevel> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Activity Level',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'This helps us estimate your daily calorie needs.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 24),
        ..._ActivityLevel.values.map((level) {
          final isSelected = selected == level;
          return GestureDetector(
            onTap: () => onSelect(level),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.mintLight : AppTheme.bgPage,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.sagePrimary
                      : AppTheme.borderSubtle,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      labels[level]!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected
                                ? AppTheme.sagePrimary
                                : AppTheme.textDark,
                          ),
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? AppTheme.sagePrimary
                        : AppTheme.borderSubtle,
                    size: 18,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
