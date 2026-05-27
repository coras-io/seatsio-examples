// Coras API calls and the transform into plain data. main.dart turns it into seats.io objects.
// Mirrors examples/vue/src/coras.js.

import 'dart:convert';
import 'package:http/http.dart' as http;

class CorasConfig {
  // Pass with --dart-define (see README). Kept out of source so the repo does not
  // hardcode an API host or distributor id.
  static const apiBase = String.fromEnvironment('CORAS_API_BASE');
  static const distributorId = String.fromEnvironment('CORAS_DISTRIBUTOR_ID');
  static const apiVersion = 'v2';

  // seats.io public key (safe to expose) and workspace region: eu | na | sa | oc
  static const seatsioPublicKey = '18511d38-1ee3-44ea-86d6-a8fcad5fe598';
  static const region = 'eu';

  static const eventId = 'dcf9ff63ab58ce482597dabfe9e27223';
  // Date to show and its performance id. instanceId is also the seats.io event key.
  // This one is [TEST] The Lion King on 2026-05-31 19:30 (sandbox).
  static const date = '2026-05-31';
  static const instanceId = '5c5677e4bf1d2aaa896fc740ab96a06a';

  static const language = 'en';
  static const currency = 'GBP';
}

// seats.io needs a color per category.
const _colors = [
  '#5c7cfa', '#37b24d', '#f59f00', '#e64980', '#7048e8',
  '#1098ad', '#f76707', '#82c91e', '#e8590c', '#ae3ec9',
];

// plain data; main.dart converts it into seatsio types
class CategoryData {
  final String key;
  final String label;
  final String color;
  CategoryData(this.key, this.label, this.color);
}

class PricingData {
  final String category;
  final num price;
  PricingData(this.category, this.price);
}

class ChartData {
  final Map<String, String> objectCategories; // seat label -> category id (available only)
  final List<CategoryData> categories;
  final List<PricingData> pricing;
  ChartData(this.objectCategories, this.categories, this.pricing);
}

Future<dynamic> _apiGet(String path, Map<String, String> params) async {
  final uri = Uri.parse('${CorasConfig.apiBase}/${CorasConfig.apiVersion}/$path')
      .replace(queryParameters: params);
  final res = await http.get(uri, headers: {
    'Content-Type': 'application/json',
    'Coras-Distributor': CorasConfig.distributorId, // tells the API which distributor is asking
  });
  if (res.statusCode != 200) {
    throw Exception('Coras API ${res.statusCode} for $path');
  }
  return jsonDecode(res.body);
}

// 1. Pick our instance from the date-filtered listing and read its price bands.
// The single-instance endpoint needs a Booking-Session header, so we skip it.
Future<Map<String, dynamic>> fetchInstance() async {
  final data = await _apiGet('theater-events/${CorasConfig.eventId}', {
    'date_start': CorasConfig.date,
    'date_end': CorasConfig.date,
    'language_code': CorasConfig.language,
  });
  final instances = (data['instances'] as List<dynamic>?) ?? [];
  final instance = instances.cast<Map<String, dynamic>>().firstWhere(
        (i) => i['instance_id'] == CorasConfig.instanceId,
        orElse: () => <String, dynamic>{},
      );
  if (instance.isEmpty) {
    throw Exception('No instance ${CorasConfig.instanceId} on ${CorasConfig.date}');
  }
  return instance;
}

// 2. Available seats, grouped by category_id (which is the price band id).
Future<dynamic> fetchSeats() {
  return _apiGet(
    'theater-events/${CorasConfig.eventId}/instances/${CorasConfig.instanceId}/seats',
    {'language_code': CorasConfig.language},
  );
}

// 3. Build the seats.io chart inputs. We only categorize available seats; main.dart sets
// objectWithoutCategorySelectable = false so the rest cannot be selected.
ChartData buildChartData(List<dynamic> seatsResponse, List<dynamic> priceBands) {
  // category_id is a number, but seats.io category keys are strings, so we stringify it.
  final objectCategories = <String, String>{};
  final usedCategoryIds = <int>[]; // raw numeric ids, used to look up the price band

  for (final group in seatsResponse) {
    final categoryId = group['category_id'] as int;
    if (!usedCategoryIds.contains(categoryId)) usedCategoryIds.add(categoryId);
    final seats = group['seats'] as Map<String, dynamic>;
    for (final seatLabel in seats.keys) {
      objectCategories[seatLabel] = categoryId.toString();
    }
  }

  final categories = <CategoryData>[];
  final pricing = <PricingData>[];
  for (var i = 0; i < usedCategoryIds.length; i++) {
    final categoryId = usedCategoryIds[i];
    final band = priceBands.cast<Map<String, dynamic>>().firstWhere(
          (b) => b['id'] == categoryId,
          orElse: () => <String, dynamic>{},
        );
    // price and label live inside price_types; take the first one
    final priceTypes = band['price_types'] as List<dynamic>?;
    final priceType = (priceTypes != null && priceTypes.isNotEmpty) ? priceTypes.first : null;
    categories.add(CategoryData(
      categoryId.toString(),
      (band['price_category'] as String?) ??
          (band['section_name'] as String?) ??
          categoryId.toString(),
      _colors[i % _colors.length],
    ));
    // minor units (7500 = 75.00); priceFormatter divides by 100.
    // priceType['min_full_price'][currency] would add the booking fee.
    final price = priceType?['price']?[CorasConfig.currency];
    if (price != null) {
      pricing.add(PricingData(categoryId.toString(), num.parse(price.toString())));
    }
  }

  return ChartData(objectCategories, categories, pricing);
}
