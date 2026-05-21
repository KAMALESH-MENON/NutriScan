import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../models/food_item.dart';
import '../providers/app_providers.dart';
import '../utils/app_theme.dart';
import 'scanner_screen.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final _plateProvider =
    StateNotifierProvider.autoDispose<_PlateNotifier, List<FoodItem>>((ref) {
  return _PlateNotifier();
});

class _PlateNotifier extends StateNotifier<List<FoodItem>> {
  _PlateNotifier() : super(<FoodItem>[]);

  void add(FoodItem item) => state = <FoodItem>[...state, item];

  void remove(String id) =>
      state = state.where((i) => i.id != id).toList();

  void clear() => state = <FoodItem>[];
}

// ── Logging Screen ────────────────────────────────────────────────────────────

class LoggingScreen extends ConsumerWidget {
  const LoggingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    if (isWide) {
      return _WideLoggingLayout(onClose: () => Navigator.of(context).pop());
    }
    return _NarrowLoggingLayout(onClose: () => Navigator.of(context).pop());
  }
}

// ── Wide: split-pane layout ───────────────────────────────────────────────────

class _WideLoggingLayout extends StatelessWidget {
  const _WideLoggingLayout({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(
        backgroundColor: AppTheme.cardWhite,
        elevation: 0,
        titleSpacing: 20,
        title: Text(
          'Log Food',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
        ),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.close),
            color: AppTheme.textMuted,
            onPressed: onClose,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Left pane: search / scan / upload
          Expanded(
            flex: 3,
            child: _SearchPane(),
          ),
          // Divider
          const VerticalDivider(width: 1, thickness: 1),
          // Right pane: plate summary (sticky)
          SizedBox(
            width: 340,
            child: _PlateSummaryPane(),
          ),
        ],
      ),
    );
  }
}

// ── Narrow: stacked layout with bottom sheet ──────────────────────────────────

class _NarrowLoggingLayout extends StatelessWidget {
  const _NarrowLoggingLayout({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPage,
      appBar: AppBar(
        backgroundColor: AppTheme.cardWhite,
        elevation: 0,
        titleSpacing: 20,
        title: Text(
          'Log Food',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
        ),
        actions: <Widget>[
          // Plate summary badge button
          Consumer(
            builder: (context, ref, _) {
              final plate = ref.watch(_plateProvider);
              return plate.isEmpty
                  ? const SizedBox.shrink()
                  : TextButton.icon(
                      icon: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppTheme.sagePrimary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${plate.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      label: const Text('Plate'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.sagePrimary,
                      ),
                      onPressed: () => _showPlateSheet(context),
                    );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _SearchPane(),
    );
  }

  void _showPlateSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.95,
        minChildSize: 0.3,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: _PlateSummaryPane(scrollController: scrollController),
        ),
      ),
    );
  }
}

// ── Search / Scan Pane ────────────────────────────────────────────────────────

class _SearchPane extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SearchPane> createState() => _SearchPaneState();
}

class _SearchPaneState extends ConsumerState<_SearchPane>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final TextEditingController _searchController = TextEditingController();
  List<_SearchResult> _results = <_SearchResult>[];
  bool _loading = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: kIsWeb ? 2 : 3,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = <_SearchResult>[]);
      return;
    }
    setState(() => _loading = true);
    try {
      final uri = Uri.parse(
        'https://world.openfoodfacts.org/cgi/search.pl'
        '?search_terms=${Uri.encodeComponent(query)}'
        '&json=1&page_size=20&fields=product_name,brands,nutriments,image_thumb_url,code',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final products =
            (data['products'] as List<dynamic>? ?? <dynamic>[])
                .cast<Map<String, dynamic>>();
        setState(() {
          _results = products.map(_parseResult).whereType<_SearchResult>().toList();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  _SearchResult? _parseResult(Map<String, dynamic> p) {
    final name = (p['product_name'] as String? ?? '').trim();
    if (name.isEmpty) return null;
    final n = (p['nutriments'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    return _SearchResult(
      barcode: p['code'] as String? ?? '',
      name: name,
      brand: p['brands'] as String? ?? '',
      imageUrl: p['image_thumb_url'] as String? ?? '',
      calories: _num(n, 'energy-kcal_100g') ?? _num(n, 'energy-kcal') ?? 0,
      protein: _num(n, 'proteins_100g') ?? 0,
      carbs: _num(n, 'carbohydrates_100g') ?? 0,
      fat: _num(n, 'fat_100g') ?? 0,
    );
  }

  double? _num(Map<String, dynamic> map, String key) {
    final v = map[key];
    if (v == null) return null;
    return (v as num).toDouble();
  }

  void _addToPlate(_SearchResult result) {
    final item = FoodItem(
      id: '${result.barcode}_${DateTime.now().microsecondsSinceEpoch}',
      barcode: result.barcode,
      name: result.name,
      brand: result.brand,
      calories: result.calories,
      protein: result.protein,
      carbs: result.carbs,
      fat: result.fat,
      quantity: 1,
      imageUrl: result.imageUrl,
      timestamp: DateTime.now(),
    );
    ref.read(_plateProvider.notifier).add(item);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${result.name} added to plate'),
        backgroundColor: AppTheme.sagePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = kIsWeb
        ? const <Widget>[
            Tab(text: 'AI Photo Upload'),
            Tab(text: 'Text Search'),
          ]
        : const <Widget>[
            Tab(text: 'AI Photo'),
            Tab(text: 'Barcode'),
            Tab(text: 'Text Search'),
          ];

    return Column(
      children: <Widget>[
        // Tab bar
        Container(
          color: AppTheme.cardWhite,
          child: TabBar(
            controller: _tabs,
            labelColor: AppTheme.sagePrimary,
            unselectedLabelColor: AppTheme.textMuted,
            indicatorColor: AppTheme.sagePrimary,
            indicatorWeight: 2,
            tabs: tabs,
          ),
        ),
        // Tab body
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: <Widget>[
              _PhotoUploadTab(),
              if (!kIsWeb) _BarcodeScanTab(),
              _TextSearchTab(
                controller: _searchController,
                results: _results,
                loading: _loading,
                onQueryChanged: (q) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 500),
                    () => _search(q),
                  );
                },
                onAdd: _addToPlate,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Photo Upload Tab ──────────────────────────────────────────────────────────

class _PhotoUploadTab extends StatefulWidget {
  @override
  State<_PhotoUploadTab> createState() => _PhotoUploadTabState();
}

class _PhotoUploadTabState extends State<_PhotoUploadTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulse;
  bool _dragOver = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: <Widget>[
          const SizedBox(height: 16),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _dragOver = true),
            onExit: (_) => setState(() => _dragOver = false),
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('AI photo analysis coming soon'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) {
                  return Container(
                    width: double.infinity,
                    height: 240,
                    decoration: BoxDecoration(
                      color: _dragOver ? AppTheme.mintLight : AppTheme.bgPage,
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                      border: Border.all(
                        color: AppTheme.sagePrimary.withOpacity(
                          _dragOver ? 1.0 : _pulse.value,
                        ),
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.mintLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            color: AppTheme.sagePrimary,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Drop a photo or click to upload',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'AI will identify food and estimate calories',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.mintLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              AnimatedBuilder(
                                animation: _pulse,
                                builder: (context, _) => Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: AppTheme.sagePrimary.withOpacity(
                                      _pulse.value,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'AI Scan Ready',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.sagePrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Supported formats: JPG, PNG, HEIC · Max 10 MB',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppTheme.textMuted,
                ),
          ),
        ],
      ),
    );
  }
}

// ── Barcode Scan Tab (mobile only) ────────────────────────────────────────────

class _BarcodeScanTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.mintLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppTheme.sagePrimary,
                size: 36,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Scan a Barcode',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Point your camera at any UPC / EAN barcode to instantly retrieve nutrition info.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                  ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ScannerScreen()),
              ),
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Open Camera Scanner'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Text Search Tab ───────────────────────────────────────────────────────────

class _TextSearchTab extends StatelessWidget {
  const _TextSearchTab({
    required this.controller,
    required this.results,
    required this.loading,
    required this.onQueryChanged,
    required this.onAdd,
  });

  final TextEditingController controller;
  final List<_SearchResult> results;
  final bool loading;
  final ValueChanged<String> onQueryChanged;
  final void Function(_SearchResult) onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: controller,
            onChanged: onQueryChanged,
            decoration: InputDecoration(
              hintText: 'Search foods, e.g. "Greek yogurt"…',
              prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      color: AppTheme.textMuted,
                      onPressed: () {
                        controller.clear();
                        onQueryChanged('');
                      },
                    )
                  : null,
            ),
          ),
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(
              color: AppTheme.sagePrimary,
              strokeWidth: 2,
            ),
          )
        else if (results.isEmpty && controller.text.isNotEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.search_off_outlined,
                    size: 40,
                    color: AppTheme.borderSubtle,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No results found',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                  ),
                ],
              ),
            ),
          )
        else if (results.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.manage_search_outlined,
                    size: 40,
                    color: AppTheme.borderSubtle,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Type to search the food database',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) =>
                  _SearchResultTile(result: results[i], onAdd: onAdd),
            ),
          ),
      ],
    );
  }
}

class _SearchResultTile extends StatefulWidget {
  const _SearchResultTile({required this.result, required this.onAdd});

  final _SearchResult result;
  final void Function(_SearchResult) onAdd;

  @override
  State<_SearchResultTile> createState() => _SearchResultTileState();
}

class _SearchResultTileState extends State<_SearchResultTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: _hovered ? const Color(0xFFF8FBFA) : AppTheme.cardWhite,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          boxShadow: AppTheme.cardShadow,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: widget.result.imageUrl.isNotEmpty
                ? Image.network(
                    widget.result.imageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallback(),
                  )
                : _fallback(),
          ),
          title: Text(
            widget.result.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
          ),
          subtitle: Text(
            '${widget.result.calories.toStringAsFixed(0)} kcal · '
            'P${widget.result.protein.toStringAsFixed(0)}g  '
            'C${widget.result.carbs.toStringAsFixed(0)}g  '
            'F${widget.result.fat.toStringAsFixed(0)}g',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppTheme.textMuted,
                ),
          ),
          trailing: _HoverAddButton(onTap: () => widget.onAdd(widget.result)),
        ),
      ),
    );
  }

  Widget _fallback() => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppTheme.bgPage,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.fastfood_outlined,
          color: AppTheme.borderSubtle,
          size: 20,
        ),
      );
}

class _HoverAddButton extends StatefulWidget {
  const _HoverAddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_HoverAddButton> createState() => _HoverAddButtonState();
}

class _HoverAddButtonState extends State<_HoverAddButton> {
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
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _hovered ? AppTheme.sagePrimary : AppTheme.mintLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.add_rounded,
            color: _hovered ? Colors.white : AppTheme.sagePrimary,
            size: 20,
          ),
        ),
      ),
    );
  }
}

// ── Plate Summary Pane ────────────────────────────────────────────────────────

class _PlateSummaryPane extends ConsumerWidget {
  const _PlateSummaryPane({this.scrollController});

  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plate = ref.watch(_plateProvider);
    final goals = ref.watch(goalsProvider);

    final totalCals = plate.fold(0.0, (s, i) => s + i.calories * i.quantity);
    final totalProtein = plate.fold(0.0, (s, i) => s + i.protein * i.quantity);
    final totalCarbs = plate.fold(0.0, (s, i) => s + i.carbs * i.quantity);
    final totalFat = plate.fold(0.0, (s, i) => s + i.fat * i.quantity);

    return Container(
      color: AppTheme.cardWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Current Plate',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${plate.length} item${plate.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                ),
                const SizedBox(height: 16),
                // Calorie badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.mintLight,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.local_fire_department_outlined,
                        color: AppTheme.sagePrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${totalCals.toStringAsFixed(0)} kcal',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: AppTheme.sagePrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'of ${goals.calories.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Macro breakdown
                Row(
                  children: <Widget>[
                    _PlateMacro(
                      label: 'P',
                      value: '${totalProtein.toStringAsFixed(0)}g',
                      color: AppTheme.proteinBlue,
                    ),
                    const SizedBox(width: 8),
                    _PlateMacro(
                      label: 'C',
                      value: '${totalCarbs.toStringAsFixed(0)}g',
                      color: AppTheme.carbsAmber,
                    ),
                    const SizedBox(width: 8),
                    _PlateMacro(
                      label: 'F',
                      value: '${totalFat.toStringAsFixed(0)}g',
                      color: AppTheme.fatsPurple,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
              ],
            ),
          ),
          // Items list
          Expanded(
            child: plate.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.dinner_dining_outlined,
                          size: 40,
                          color: AppTheme.borderSubtle,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Your plate is empty',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: AppTheme.textMuted,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Search and add foods to log',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppTheme.borderSubtle),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: plate.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _PlateItemRow(
                      item: plate[i],
                      onRemove: () =>
                          ref.read(_plateProvider.notifier).remove(plate[i].id),
                    ),
                  ),
          ),
          // CTA
          if (plate.isNotEmpty)
            _ConfirmLogButton(
              plate: plate,
              onConfirm: () async {
                final notifier = ref.read(dailyLogProvider.notifier);
                for (final item in plate) {
                  await notifier.addFoodItem(item);
                }
                ref.read(_plateProvider.notifier).clear();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${plate.length} item${plate.length == 1 ? '' : 's'} logged successfully',
                      ),
                      backgroundColor: AppTheme.sagePrimary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                      ),
                    ),
                  );
                  Navigator.of(context).pop();
                }
              },
            ),
        ],
      ),
    );
  }
}

class _PlateMacro extends StatelessWidget {
  const _PlateMacro({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlateItemRow extends StatelessWidget {
  const _PlateItemRow({required this.item, required this.onRemove});

  final FoodItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgPage,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                        fontSize: 13,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '×${item.quantity} · ${(item.calories * item.quantity).toStringAsFixed(0)} kcal',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.textMuted,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16),
            color: AppTheme.textMuted,
            onPressed: onRemove,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }
}

class _ConfirmLogButton extends StatefulWidget {
  const _ConfirmLogButton({required this.plate, required this.onConfirm});

  final List<FoodItem> plate;
  final Future<void> Function() onConfirm;

  @override
  State<_ConfirmLogButton> createState() => _ConfirmLogButtonState();
}

class _ConfirmLogButtonState extends State<_ConfirmLogButton> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: FilledButton.icon(
        onPressed: _loading
            ? null
            : () async {
                setState(() => _loading = true);
                await widget.onConfirm();
                if (mounted) setState(() => _loading = false);
              },
        icon: _loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.check_rounded),
        label: Text(
          _loading
              ? 'Saving…'
              : 'Confirm & Log ${widget.plate.length} item${widget.plate.length == 1 ? '' : 's'}',
        ),
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 50),
          backgroundColor: AppTheme.sagePrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
        ),
      ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _SearchResult {
  const _SearchResult({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final String barcode;
  final String name;
  final String brand;
  final String imageUrl;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
}
