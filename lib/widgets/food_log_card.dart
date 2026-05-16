import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/food_item.dart';

class FoodLogCard extends StatelessWidget {
  const FoodLogCard({super.key, required this.item});

  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final image = item.imageUrl.trim();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: image.isNotEmpty
              ? Image.network(
                  image,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _fallbackAvatar(context),
                )
              : _fallbackAvatar(context),
        ),
        title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${item.quantity}x • ${item.calories.toStringAsFixed(0)} kcal • ${DateFormat('hh:mm a').format(item.timestamp)}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text('P ${item.protein.toStringAsFixed(0)}g'),
            Text('C ${item.carbs.toStringAsFixed(0)}g'),
            Text('F ${item.fat.toStringAsFixed(0)}g'),
          ],
        ),
      ),
    );
  }

  Widget _fallbackAvatar(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
      ),
      child: const Icon(Icons.restaurant),
    );
  }
}
