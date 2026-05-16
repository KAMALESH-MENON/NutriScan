import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/food_item.dart';
import '../providers/app_providers.dart';
import '../widgets/error_state.dart';
import '../widgets/skeleton_loader.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({super.key, required this.barcode});

  final String barcode;

  @override
  ConsumerState<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productLookupProvider(widget.barcode));

    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: productState.when(
        data: (product) => _buildContent(context, product),
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const <Widget>[
            SkeletonLoader(height: 220),
            SizedBox(height: 16),
            SkeletonLoader(height: 24),
            SizedBox(height: 12),
            SkeletonLoader(height: 90),
          ],
        ),
        error: (error, _) => ErrorState(
          message: error.toString(),
          onRetry: () => ref.refresh(productLookupProvider(widget.barcode)),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, FoodItem product) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: 1.5,
            child: product.imageUrl.isNotEmpty
                ? Image.network(
                    product.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _imageFallback(context),
                  )
                : _imageFallback(context),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          product.name,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        if ((product.brand ?? '').isNotEmpty) Text('Brand: ${product.brand}'),
        Text('Serving: ${product.servingSize ?? 'N/A'}'),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                _macroRow(
                  'Calories',
                  '${product.calories.toStringAsFixed(0)} kcal',
                ),
                _macroRow('Protein', '${product.protein.toStringAsFixed(1)} g'),
                _macroRow('Carbs', '${product.carbs.toStringAsFixed(1)} g'),
                _macroRow('Fat', '${product.fat.toStringAsFixed(1)} g'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            const Text('Quantity'),
            const Spacer(),
            IconButton(
              onPressed: _quantity > 1
                  ? () => setState(() => _quantity--)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(
              '$_quantity',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            IconButton(
              onPressed: () => setState(() => _quantity++),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () async {
            final item = product.copyWith(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              quantity: _quantity,
              timestamp: DateTime.now(),
            );
            await ref.read(dailyLogProvider.notifier).addFoodItem(item);
            if (!mounted) {
              return;
            }
            ScaffoldMessenger.of(
              this.context,
            ).showSnackBar(const SnackBar(content: Text('Added to daily log')));
            Navigator.of(this.context).pop();
          },
          icon: const Icon(Icons.add_task_outlined),
          label: const Text('Add to Daily Log'),
        ),
      ],
    );
  }

  Widget _macroRow(String name, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Text(name),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _imageFallback(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: const Center(child: Icon(Icons.no_food_outlined, size: 42)),
    );
  }
}
