import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/daily_goals.dart';
import '../models/food_item.dart';
import '../models/nutrition_totals.dart';
import '../providers/app_providers.dart';
import '../utils/app_theme.dart';
import '../utils/nutrition_utils.dart';
import '../widgets/error_state.dart';
import '../widgets/skeleton_loader.dart';
import 'logging_screen.dart';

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
    final authState = ref.watch(authProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(
        backgroundColor: AppTheme.cardWhite,
        elevation: 0,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _greeting(authState.email),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
            ),
            Text(
              DateFormat('EEEE, d MMMM').format(selectedDate),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined, size: 20),
            color: AppTheme.textMuted,
            tooltip: 'Change date',
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now(),
                initialDate: selectedDate,
              );
              if (picked == null || !mounted) return;
              ref.read(selectedDateProvider.notifier).state =
                  DateTime(picked.year, picked.month, picked.day);
              await _load();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: isWide
          ? null
          : FloatingActionButton.extended(
              heroTag: 'log_food_fab',
              backgroundColor: AppTheme.sagePrimary,
              foregroundColor: Colors.white,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LoggingScreen()),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Log Food'),
            ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.sagePrimary,
        child: logState.when(
          data: (items) {
            final totals = NutritionUtils.totalsFromItems(items);
            return _DashboardBody(
              items: items,
              totals: totals,
              goals: goals,
              waterMl: waterMl,
              selectedDate: selectedDate,
              onWaterAdd: (amount) =>
                  ref.read(waterIntakeProvider.notifier).add(amount, selectedDate),
            );
          },
          loading: () => ListView(
            padding: const EdgeInsets.all(20),
            children: const <Widget>[
              SkeletonLoader(height: 280),
              SizedBox(height: 16),
              SkeletonLoader(height: 100),
              SizedBox(height: 16),
              SkeletonLoader(height: 80),
              SizedBox(height: 12),
              SkeletonLoader(height: 80),
            ],
          ),
          error: (error, _) => ErrorState(message: error.toString(), onRetry: _load),
        ),
      ),
    );
  }

  String _greeting(String? email) {
    final hour = DateTime.now().hour;
    final name = email?.split('@').first ?? 'there';
    if (hour < 12) return 'Good morning, $name';
    if (hour < 17) return 'Good afternoon, $name';
    return 'Good evening, $name';
  }
}

// ── Dashboard body ────────────────────────────────────────────────────────────

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.items,
    required this.totals,
    required this.goals,
    required this.waterMl,
    required this.selectedDate,
    required this.onWaterAdd,
  });

  final List<FoodItem> items;
  final NutritionTotals totals;
  final DailyGoals goals;
  final int waterMl;
  final DateTime selectedDate;
  final void Function(int) onWaterAdd;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 800;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: <Widget>[
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 3,
                child: _CalorieSummaryCard(totals: totals, goals: goals),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  children: <Widget>[
                    _WaterCard(waterMl: waterMl, goals: goals, onAdd: onWaterAdd),
                    const SizedBox(height: 16),
                    _MacroBreakdownCard(totals: totals),
                  ],
                ),
              ),
            ],
          )
        else ...<Widget>[
          _CalorieSummaryCard(totals: totals, goals: goals),
          const SizedBox(height: 16),
          _WaterCard(waterMl: waterMl, goals: goals, onAdd: onWaterAdd),
        ],
        const SizedBox(height: 24),
        _MealTimelineSection(items: items),
      ],
    );
  }
}

// ── Calorie Summary Card (ring + macro bars) ──────────────────────────────────

class _CalorieSummaryCard extends StatelessWidget {
  const _CalorieSummaryCard({required this.totals, required this.goals});

  final NutritionTotals totals;
  final DailyGoals goals;

  @override
  Widget build(BuildContext context) {
    final consumed = totals.calories;
    final target = goals.calories;
    final remaining = (target - consumed).clamp(0.0, target);
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    final isOver = consumed > target && target > 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                "Today's Calories",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOver
                      ? AppTheme.dangerRed.withOpacity(0.12)
                      : AppTheme.mintLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isOver
                      ? '${(consumed - target).toStringAsFixed(0)} kcal over'
                      : '${remaining.toStringAsFixed(0)} kcal left',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOver ? AppTheme.dangerRed : AppTheme.sagePrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // Circular ring chart
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    CustomPaint(
                      size: const Size(140, 140),
                      painter: _RingPainter(
                        progress: progress,
                        ringColor: isOver ? AppTheme.dangerRed : AppTheme.sagePrimary,
                        bgColor: isOver
                            ? AppTheme.dangerRed.withOpacity(0.12)
                            : AppTheme.mintLight,
                        strokeWidth: 14,
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          consumed.toStringAsFixed(0),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textDark,
                              ),
                        ),
                        Text(
                          'of ${target.toStringAsFixed(0)}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppTheme.textMuted),
                        ),
                        Text(
                          'kcal',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              // Macro bars
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _MacroBar(
                      label: 'Protein',
                      consumed: totals.protein,
                      target: goals.protein,
                      color: AppTheme.proteinBlue,
                    ),
                    const SizedBox(height: 16),
                    _MacroBar(
                      label: 'Carbs',
                      consumed: totals.carbs,
                      target: goals.carbs,
                      color: AppTheme.carbsAmber,
                    ),
                    const SizedBox(height: 16),
                    _MacroBar(
                      label: 'Fats',
                      consumed: totals.fat,
                      target: goals.fat,
                      color: AppTheme.fatsPurple,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.consumed,
    required this.target,
    required this.color,
  });

  final String label;
  final double consumed;
  final double target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    final over = consumed > target && target > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
            ),
            Text(
              '${consumed.toStringAsFixed(0)}g / ${target.toStringAsFixed(0)}g',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: over ? AppTheme.dangerRed : AppTheme.textMuted,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: color.withOpacity(0.12),
            valueColor: AlwaysStoppedAnimation<Color>(
              over ? AppTheme.dangerRed : color,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Water Card ────────────────────────────────────────────────────────────────

class _WaterCard extends StatelessWidget {
  const _WaterCard({
    required this.waterMl,
    required this.goals,
    required this.onAdd,
  });

  final int waterMl;
  final DailyGoals goals;
  final void Function(int) onAdd;

  @override
  Widget build(BuildContext context) {
    final progress =
        goals.waterMl > 0 ? (waterMl / goals.waterMl).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.water_drop_outlined, color: AppTheme.waterBlue, size: 18),
              const SizedBox(width: 8),
              Text(
                'Water Intake',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
              ),
              const Spacer(),
              Text(
                '$waterMl / ${goals.waterMl} ml',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppTheme.textMuted,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFDEF0F8),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.waterBlue),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              _WaterButton(
                label: '-250ml',
                onTap: waterMl > 0 ? () => onAdd(-250) : null,
              ),
              const SizedBox(width: 8),
              _WaterButton(label: '+250ml', onTap: () => onAdd(250), filled: true),
              const SizedBox(width: 8),
              _WaterButton(label: '+500ml', onTap: () => onAdd(500), filled: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterButton extends StatefulWidget {
  const _WaterButton({required this.label, required this.onTap, this.filled = false});

  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  State<_WaterButton> createState() => _WaterButtonState();
}

class _WaterButtonState extends State<_WaterButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.filled
                ? (_hovered ? const Color(0xFF3A92B6) : AppTheme.waterBlue)
                : (_hovered ? AppTheme.bgPage : AppTheme.cardWhite),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.filled ? Colors.transparent : AppTheme.borderSubtle,
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: widget.filled
                  ? Colors.white
                  : (widget.onTap == null
                      ? AppTheme.borderSubtle
                      : AppTheme.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Macro breakdown card (wide layout sidebar) ────────────────────────────────

class _MacroBreakdownCard extends StatelessWidget {
  const _MacroBreakdownCard({required this.totals});

  final NutritionTotals totals;

  @override
  Widget build(BuildContext context) {
    final totalG = totals.protein + totals.carbs + totals.fat;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Macro Split',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _MacroStat(
                  label: 'Protein',
                  value: '${totals.protein.toStringAsFixed(0)}g',
                  pct: totalG > 0 ? totals.protein / totalG : 0,
                  color: AppTheme.proteinBlue,
                ),
              ),
              Expanded(
                child: _MacroStat(
                  label: 'Carbs',
                  value: '${totals.carbs.toStringAsFixed(0)}g',
                  pct: totalG > 0 ? totals.carbs / totalG : 0,
                  color: AppTheme.carbsAmber,
                ),
              ),
              Expanded(
                child: _MacroStat(
                  label: 'Fats',
                  value: '${totals.fat.toStringAsFixed(0)}g',
                  pct: totalG > 0 ? totals.fat / totalG : 0,
                  color: AppTheme.fatsPurple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroStat extends StatelessWidget {
  const _MacroStat({
    required this.label,
    required this.value,
    required this.pct,
    required this.color,
  });

  final String label;
  final String value;
  final double pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          '${(pct * 100).toStringAsFixed(0)}%',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.textMuted,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.textMuted,
              ),
        ),
      ],
    );
  }
}

// ── Meal Timeline ─────────────────────────────────────────────────────────────

class _MealTimelineSection extends StatelessWidget {
  const _MealTimelineSection({required this.items});

  final List<FoodItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              "Today's Meals",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
            ),
            const Spacer(),
            Text(
              '${items.length} item${items.length == 1 ? '' : 's'}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 48),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              children: <Widget>[
                Icon(Icons.restaurant_outlined, size: 40, color: AppTheme.borderSubtle),
                const SizedBox(height: 12),
                Text(
                  'No meals logged yet',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap "Log Food" to add your first meal',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.borderSubtle,
                      ),
                ),
              ],
            ),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MealTimelineItem(item: item),
            ),
          ),
      ],
    );
  }
}

class _MealTimelineItem extends StatelessWidget {
  const _MealTimelineItem({required this.item});

  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('HH:mm').format(item.timestamp);
    final totalCals = (item.calories * item.quantity).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 40,
            child: Text(
              timeStr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(
              color: AppTheme.sagePrimary,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '×${item.quantity}'
                  '  ·  P ${(item.protein * item.quantity).toStringAsFixed(0)}g'
                  '  ·  C ${(item.carbs * item.quantity).toStringAsFixed(0)}g'
                  '  ·  F ${(item.fat * item.quantity).toStringAsFixed(0)}g',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.bgPage,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$totalCals kcal',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ring chart custom painter ─────────────────────────────────────────────────

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.ringColor,
    required this.bgColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color ringColor;
  final Color bgColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi,
      false,
      Paint()
        ..color = bgColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = ringColor
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.ringColor != ringColor;
}

