import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/food_item.dart';

class ProductLookupException implements Exception {
  ProductLookupException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OpenFoodFactsService {
  OpenFoodFactsService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<FoodItem> fetchProductByBarcode(String barcode) async {
    final uri = Uri.parse(
      'https://world.openfoodfacts.org/api/v0/product/$barcode.json',
    );

    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw ProductLookupException(
          'API request failed (${response.statusCode}).',
        );
      }

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final status = payload['status'] as int? ?? 0;
      if (status != 1) {
        throw ProductLookupException('Product not found for barcode $barcode.');
      }

      final product =
          (payload['product'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};
      final nutriments =
          (product['nutriments'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};

      final servingSize =
          product['serving_size']?.toString().trim().isNotEmpty == true
          ? product['serving_size'].toString().trim()
          : '100 g';

      return FoodItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        barcode: barcode,
        name: _readString(product, const [
          'product_name_en',
          'product_name',
          'generic_name',
        ], fallback: 'Unknown Product'),
        brand: _readString(product, const ['brands']),
        calories: _readNutrition(nutriments, const [
          'energy-kcal_serving',
          'energy-kcal_100g',
          'energy-kcal',
        ]),
        protein: _readNutrition(nutriments, const [
          'proteins_serving',
          'proteins_100g',
          'proteins',
        ]),
        carbs: _readNutrition(nutriments, const [
          'carbohydrates_serving',
          'carbohydrates_100g',
          'carbohydrates',
        ]),
        fat: _readNutrition(nutriments, const [
          'fat_serving',
          'fat_100g',
          'fat',
        ]),
        quantity: 1,
        imageUrl: _readString(product, const ['image_front_url', 'image_url']),
        servingSize: servingSize,
        timestamp: DateTime.now(),
      );
    } on ProductLookupException {
      rethrow;
    } catch (_) {
      throw ProductLookupException(
        'Could not load product right now. Please check your connection and try again.',
      );
    }
  }

  double _readNutrition(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      final value = source[key];
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return 0;
  }

  String _readString(
    Map<String, dynamic> source,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final key in keys) {
      final value = source[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        return value;
      }
    }
    return fallback;
  }
}
