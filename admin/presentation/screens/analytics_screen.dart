import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      final s = ref.read(adminDashboardControllerProvider);
      if (!s.isLoading && s.dashboard.isEmpty) {
        ref.read(adminDashboardControllerProvider.notifier).loadInitial();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminDashboardControllerProvider);
    final analyticsAsync = ref.watch(adminAnalyticsProvider);
    // analyticsAsync used for future real chart data integration
    final _ = analyticsAsync;
    final dashboard = state.dashboard;
    final totalOrders = _nestedInt(dashboard, 'orders', 'total');
    final revenue = _nestedDouble(dashboard, 'orders', 'revenue');

    if (state.isLoading && dashboard.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(adminDashboardControllerProvider.notifier).loadInitial(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Analytics Dashboard', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
              Text('Comprehensive insights and performance metrics', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              AdminStatCard(label: 'Total Orders', value: '$totalOrders', icon: Icons.shopping_cart, color: AppPalette.tan),
              AdminStatCard(label: 'Total Revenue', value: 'PHP ${revenue.toStringAsFixed(0)}', icon: Icons.payments, color: AppPalette.brownLight.withAlpha(100)),
              AdminStatCard(label: 'Growth Rate', value: '12.5%', icon: Icons.trending_up, color: AppPalette.tan.withAlpha(180)),
              AdminStatCard(label: 'Avg Rating', value: '4.3', icon: Icons.star, color: AppPalette.beigeBackground),
            ],
          ),
          const SizedBox(height: 20),
          _ChartCard(title: 'Monthly Revenue', icon: Icons.area_chart, height: 180),
          const SizedBox(height: 16),
          _ChartCard(title: 'User Growth', icon: Icons.people, height: 160),
          const SizedBox(height: 20),
          const AdminSectionTitle('Top Performing Products'),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            child: Column(children: _topProducts.map((p) => _TopProductTile(product: p)).toList()),
          ),
          const SizedBox(height: 20),
          const AdminSectionTitle('Key Metrics'),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _MetricRow(label: 'Conversion Rate', value: '3.2%'),
                  _MetricRow(label: 'Avg Order Value', value: 'PHP ${revenue > 0 && totalOrders > 0 ? (revenue / totalOrders).toStringAsFixed(0) : "0"}'),
                  _MetricRow(label: 'Customer Retention', value: '68.4%'),
                  _MetricRow(label: 'Active Sellers', value: '${_nestedInt(dashboard, 'users', 'sellers')}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _ChartCard(title: 'Order Status Distribution', icon: Icons.donut_large, height: 160),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  int _nestedInt(Map<String, dynamic> data, String k1, String k2) {
    final v = data[k1];
    if (v is Map<String, dynamic>) return (v[k2] as num?)?.toInt() ?? 0;
    return 0;
  }

  double _nestedDouble(Map<String, dynamic> data, String k1, String k2) {
    final v = data[k1];
    if (v is Map<String, dynamic>) return (v[k2] as num?)?.toDouble() ?? 0;
    return 0;
  }
}

const _topProducts = [
  {'name': 'Premium Dog Food', 'category': 'Food', 'sales': 124, 'revenue': 'PHP 105,400', 'rating': 4.8},
  {'name': 'Natural Cat Treats', 'category': 'Treats', 'sales': 92, 'revenue': 'PHP 29,440', 'rating': 4.6},
  {'name': 'Pet Shampoo Organic', 'category': 'Grooming', 'sales': 78, 'revenue': 'PHP 21,840', 'rating': 4.5},
  {'name': 'Dog Collar Leather', 'category': 'Accessories', 'sales': 65, 'revenue': 'PHP 29,250', 'rating': 4.3},
  {'name': 'Cat Scratching Post', 'category': 'Toys', 'sales': 41, 'revenue': 'PHP 49,200', 'rating': 4.7},
];

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.icon, required this.height});
  final String title;
  final IconData icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Icon(icon, color: AppPalette.brownDark, size: 18), const SizedBox(width: 8), Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))]),
            const SizedBox(height: 14),
            Container(
              height: height,
              decoration: BoxDecoration(color: AppPalette.beigeBackground, borderRadius: BorderRadius.circular(12)),
              child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 36, color: AppPalette.brownLight), const SizedBox(height: 8), Text('$title Chart', style: const TextStyle(color: AppPalette.accentText, fontSize: 13))])),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopProductTile extends StatelessWidget {
  const _TopProductTile({required this.product});
  final Map<String, dynamic> product;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: AppPalette.tan, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.pets, color: AppPalette.brownDark, size: 22)),
      title: Text(product['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text('${product['category']} · ${product['sales']} sold', style: const TextStyle(fontSize: 12, color: AppPalette.accentText)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(product['revenue'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppPalette.brownDark)),
          Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.star, size: 12, color: Colors.amber), const SizedBox(width: 2), Text('${product['rating']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))]),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [Expanded(child: Text(label, style: const TextStyle(color: AppPalette.accentText, fontSize: 14))), Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppPalette.brownDark))]),
    );
  }
}
