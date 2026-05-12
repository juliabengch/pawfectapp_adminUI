import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:pawfect_finds_mobile/src/core/ui/app_toast.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

const _kProductStatuses = ['All', 'active', 'inactive', 'out_of_stock'];

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _statusFilter = 'All';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(adminProductsProvider);
    final dashState = ref.watch(adminDashboardControllerProvider);

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text('Error: $e', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => ref.invalidate(adminProductsProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: FilledButton.styleFrom(backgroundColor: AppPalette.brownDark),
            ),
          ],
        ),
      ),
      data: (products) {
        final filtered = products.where((p) {
          final status = p['status']?.toString() ?? '';
          final name = p['name']?.toString() ?? '';
          final matchStatus = _statusFilter == 'All' || status == _statusFilter;
          final matchSearch = _search.isEmpty || name.toLowerCase().contains(_search.toLowerCase());
          return matchStatus && matchSearch;
        }).toList();

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(adminProductsProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Product Management', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
                  Text('Monitor and manage all products on the platform', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  AdminStatCard(label: 'Total', value: '${products.length}', icon: Icons.inventory_2, color: AppPalette.tan),
                  AdminStatCard(label: 'Active', value: '${products.where((p) => p['status'] == 'active').length}', icon: Icons.check_circle, color: AppPalette.brownLight.withAlpha(100)),
                  AdminStatCard(label: 'Inactive', value: '${products.where((p) => p['status'] == 'inactive').length}', icon: Icons.block, color: AppPalette.beigeBackground),
                  AdminStatCard(label: 'Out of Stock', value: '${products.where((p) => p['status'] == 'out_of_stock').length}', icon: Icons.remove_shopping_cart, color: AppPalette.brownLight.withAlpha(80)),
                ],
              ),
              const SizedBox(height: 20),
              AdminSearchBar(hint: 'Search products...', onChanged: (v) => setState(() => _search = v)),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _kProductStatuses.map((s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: AdminFilterChip(
                      label: s == 'All' ? 'All' : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' '),
                      isSelected: _statusFilter == s,
                      onTap: () => setState(() => _statusFilter = s),
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 20),
              if (filtered.isEmpty)
                const AdminEmptyState(icon: Icons.inventory_2, message: 'No products match the current filters.')
              else
                ...filtered.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ProductCard(
                        product: p,
                        isActing: dashState.isActing,
                        onViewDetails: () => _showDetails(context, p),
                        onToggleStatus: () => _toggleStatus(context, p),
                      ),
                    )),
              if (dashState.errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(dashState.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showDetails(BuildContext context, Map<String, dynamic> product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ProductDetailsSheet(product: product),
    );
  }

  void _toggleStatus(BuildContext context, Map<String, dynamic> product) {
    final current = product['status']?.toString() ?? 'inactive';
    final isActive = current == 'active';
    final newStatus = isActive ? 'inactive' : 'active';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isActive ? 'Deactivate Product' : 'Activate Product'),
        content: Text(isActive
            ? 'Deactivate "${product['name']}"?'
            : 'Activate "${product['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: isActive ? Colors.orange : Colors.green),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminRemoteDataSourceProvider)
                  .updateProductStatus(productId: product['id'], status: newStatus)
                  .then((_) {
                ref.invalidate(adminProductsProvider);
                AppToast.success('Product ${isActive ? 'deactivated' : 'activated'}');
              }).catchError((e) {
                AppToast.error('Failed to update product');
              });
            },
            child: Text(isActive ? 'Deactivate' : 'Activate'),
          ),
        ],
      ),
    );
  }
}

// ── Product Details Sheet ─────────────────────────────────────────────────────

class _ProductDetailsSheet extends StatelessWidget {
  const _ProductDetailsSheet({required this.product});
  final Map<String, dynamic> product;

  @override
  Widget build(BuildContext context) {
    final status = product['status']?.toString() ?? 'unknown';
    final stock = (product['stock_quantity'] as num?)?.toInt() ?? 0;
    final price = product['price'] != null ? 'PHP ${(product['price'] as num).toStringAsFixed(2)}' : '-';
    final stockColor = stock == 0 ? Colors.red : stock <= 10 ? Colors.orange : Colors.green;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(24),
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppPalette.brownLight, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(width: 64, height: 64, decoration: BoxDecoration(color: AppPalette.tan, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.pets, color: AppPalette.brownDark, size: 32)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product['name']?.toString() ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppPalette.brownDark)),
                    Text('ID: ${product['id']}', style: const TextStyle(color: AppPalette.accentText, fontSize: 12)),
                  ],
                ),
              ),
              StatusBadge(status),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          _DetailRow(label: 'Product ID', value: product['id']?.toString() ?? '-'),
          _DetailRow(label: 'Price', value: price),
          _DetailRow(label: 'Seller ID', value: product['seller_id']?.toString() ?? '-'),
          _DetailRow(label: 'Category ID', value: product['category_id']?.toString() ?? '-'),
          _DetailRow(label: 'Status', value: status[0].toUpperCase() + status.substring(1)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                const SizedBox(width: 100, child: Text('Stock', style: TextStyle(color: AppPalette.accentText, fontSize: 14))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: stockColor.withAlpha(30), borderRadius: BorderRadius.circular(8)),
                  child: Text('$stock units', style: TextStyle(color: stockColor, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(backgroundColor: AppPalette.brownDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(color: AppPalette.accentText, fontSize: 14))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppPalette.brownDark))),
        ],
      ),
    );
  }
}

// ── Product Card ──────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.isActing, required this.onViewDetails, required this.onToggleStatus});
  final Map<String, dynamic> product;
  final bool isActing;
  final VoidCallback onViewDetails;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final stock = (product['stock_quantity'] as num?)?.toInt() ?? 0;
    final status = product['status']?.toString() ?? 'unknown';
    final price = product['price'] != null ? 'PHP ${(product['price'] as num).toStringAsFixed(2)}' : '-';
    final stockColor = stock == 0 ? Colors.red : stock <= 10 ? Colors.orange : Colors.green;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: AppPalette.tan, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.pets, color: AppPalette.brownDark, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(product['name']?.toString() ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                      StatusBadge(status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('ID: ${product['id']?.toString() ?? '-'}', style: const TextStyle(color: AppPalette.accentText, fontSize: 11)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(price, style: const TextStyle(fontWeight: FontWeight.w700, color: AppPalette.brownDark)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: stockColor.withAlpha(30), borderRadius: BorderRadius.circular(6)),
                        child: Text('Stock: $stock', style: TextStyle(color: stockColor, fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onViewDetails,
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), padding: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                          child: const Text('View Details', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isActing ? null : onToggleStatus,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: status == 'active' ? Colors.orange : Colors.green),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            status == 'active' ? 'Deactivate' : 'Activate',
                            style: TextStyle(fontSize: 12, color: status == 'active' ? Colors.orange : Colors.green),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
