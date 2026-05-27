import 'package:flutter/material.dart';
import 'package:seatsio/seatsio.dart';

import 'coras.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Coras + seats.io (Flutter)',
      home: SeatMapScreen(),
    );
  }
}

class SeatMapScreen extends StatefulWidget {
  const SeatMapScreen({super.key});

  @override
  State<SeatMapScreen> createState() => _SeatMapScreenState();
}

class _SeatMapScreenState extends State<SeatMapScreen> {
  SeatingChartConfig? _config;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // call the API first, transform, then build the chart config
      final results = await Future.wait([fetchInstance(), fetchSeats()]);
      final instance = results[0] as Map<String, dynamic>;
      final seatsResponse = results[1] as List<dynamic>;
      final priceBands = (instance['price_bands'] as List<dynamic>?) ?? [];

      final data = buildChartData(seatsResponse, priceBands);
      setState(() => _config = _buildConfig(data));
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  SeatingChartConfig _buildConfig(ChartData data) {
    return SeatingChartConfig.init().rebuild((b) => b
      ..workspaceKey = CorasConfig.seatsioPublicKey
      ..eventKey = CorasConfig.instanceId
      ..region = CorasConfig.region
      // only categorized (available) seats can be selected
      ..objectWithoutCategorySelectable = false
      // minor units, so 7500 becomes GBP 75.00
      ..priceFormatter = ((num price) => '${CorasConfig.currency} ${(price / 100).toStringAsFixed(2)}')
      ..categories.replace(data.categories.map((c) => SeatsioCategory((cb) => cb
        ..key = c.key
        ..label = c.label
        ..color = c.color)))
      ..objectCategories.replace(data.objectCategories)
      ..pricing.replace(data.pricing.map((p) => PricingForCategory((pb) => pb
        ..category = p.category
        ..price = p.price))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coras + seats.io')),
      body: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : _config == null
              ? const Center(child: Text('Loading seat data from the Coras API...'))
              : SeatsioWebView(
                  onWebViewCreated: (controller) => controller.reload(_config!),
                  // demo only: log instead of making a reservation call
                  onObjectSelected: (object, type) =>
                      debugPrint('selected ${object.label} category ${object.category?.label}'),
                  onObjectDeselected: (object, type) =>
                      debugPrint('deselected ${object.label}'),
                ),
    );
  }
}
