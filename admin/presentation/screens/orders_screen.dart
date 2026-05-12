import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

const _kStatuses = ['All', 'pending', 'confirmed', 'preparing', 'shipped', 'delivered', 'cancelled'];
const _kUpdateStatuses = ['pending', 'confirmed', 'preparing', 'shipped', 'delivered', 'cancelled'];

// Provider for orders list
final _ordersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final remote = ref.watch(adminRemoteDataSourceProvider);
  return remote.getOrders();
});

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _statusFilter = 'All';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final dashState = ref.watch(adminDashboardControllerProvider);
    final ordersAsync = ref.watch(_ordersProvider);
    final totalOrders = _nestedInt(dashState.dashboard, 'orders', 'total');
    final revenue = _nestedDouble(dashState.dashboard, 'orders', 'revenue');

    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading orders: $e', style: const TextStyle(color: Colors.red))),
      data: (orders) {
        final visible = orders.where((o) {
          final status = o['status']?.toString() ?? '';
          final id = o['id']?.toString() ?? '';
          final matchStatus = _statusFilter == 'All' || status.toLowerCase() == _statusFilter.toLowerCase();
          final matchSearch = _search.isEmpty || id.toLowerCase().contains(_search.toLowerCase());
          return matchStatus && matchSearch;
        }).toList();

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(_ordersProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order Management', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
                  Text('Monitor all orders across the platform', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  AdminStatCard(label: 'Total Orders', value: '$totalOrders', icon: Icons.shopping_cart, color: AppPalette.tan),
                  AdminStatCard(label: 'Total Revenue', value: 'PHP ${revenue.toStringAsFixed(0)}', icon: Icons.payments, color: AppPalette.brownLight.withAlpha(100)),
                ],
              ),
              const SizedBox(height: 20),
              AdminSearchBar(hint: 'Search by order ID...', onChanged: (v) => setState(() => _search = v)),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _kStatuses.map((s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: AdminFilterChip(
                      label: s == 'All' ? 'All' : s[0].toUpperCase() + s.substring(1),
                      isSelected: _statusFilter == s,
                      onTap: () => setState(() => _statusFilter = s),
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 20),
              if (visible.isEmpty)
                const AdminEmptyState(icon: Icons.shopping_cart, message: 'No orders match the current filters.')
              else
                ...visible.map((o) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _OrderCard(
                        order: o,
                        isActing: dashState.isActing,
                        onViewDetails: () => _showOrderDetails(context, o),
                        onUpdate: () => _showUpdateStatus(context, o),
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

  void _showOrderDetails(BuildContext context, Map<String, dynamic> order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _OrderDetailsSheet(order: order),
    );
  }

  void _showUpdateStatus(BuildContext context, Map<String, dynamic> order) {
    final currentStatus = order['status']?.toString() ?? 'pending';
    String selected = _kUpdateStatuses.contains(currentStatus) ? currentStatus : _kUpdateStatuses.first;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Update Order #${order['id']}'),
          content: DropdownButtonFormField<String>(
            initialValue: selected,
            decoration: InputDecoration(
              labelText: 'New Status',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            items: _kUpdateStatuses.map((s) => DropdownMenuItem(
              value: s,
              child: Text(s[0].toUpperCase() + s.substring(1)),
            )).toList(),
            onChanged: (v) { if (v != null) setDialogState(() => selected = v); },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppPalette.brownDark),
              onPressed: () {
                Navigator.pop(ctx);
                ref.read(adminDashboardControllerProvider.notifier)
                    .updateOrderStatus(orderId: order['id'], status: selected);
                // Refresh orders list after update
                Future<void>.delayed(const Duration(milliseconds: 500), () {
                  if (mounted) ref.invalidate(_ordersProvider);
                });
              },
              child: const Text('Update'),
            ),
          ],
        ),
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

// ── Order Details Bottom Sheet ────────────────────────────────────────────────

class _OrderDetailsSheet extends StatelessWidget {
  const _OrderDetailsSheet({required this.order});
  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    final status = order['status']?.toString() ?? 'unknown';
    final id = order['id']?.toString() ?? '-';
    final total = order['total_amount'] != null ? 'PHP ${(order['total_amount'] as num).toStringAsFixed(2)}' : '-';
    final payment = order['payment_method']?.toString().toUpperCase() ?? '-';
    final date = order['created_at']?.toString().split('T').first ?? '-';
    final userId = order['user_id']?.toString() ?? '-';
    final sellerId = order['seller_id']?.toString() ?? '-';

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
              Text('#$id', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: AppPalette.brownDark)),
              const Spacer(),
              StatusBadge(status),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          _DetailRow(label: 'Order ID', value: id),
          _DetailRow(label: 'Customer ID', value: userId),
          _DetailRow(label: 'Seller ID', value: sellerId),
          _DetailRow(label: 'Total', value: total),
          _DetailRow(label: 'Payment', value: payment),
          _DetailRow(label: 'Date', value: date),
          _DetailRow(label: 'Status', value: status[0].toUpperCase() + status.substring(1)),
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

// ── Order Card ────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.isActing, required this.onViewDetails, required this.onUpdate});
  final Map<String, dynamic> order;
  final bool isActing;
  final VoidCallback onViewDetails;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final status = order['status']?.toString() ?? 'unknown';
    final id = order['id']?.toString() ?? '-';
    final total = order['total_amount'] != null ? 'PHP ${(order['total_amount'] as num).toStringAsFixed(2)}' : '-';
    final payment = order['payment_method']?.toString().toUpperCase() ?? '-';
    final date = order['created_at']?.toString().split('T').first ?? '-';
    final canUpdate = status != 'delivered' && status != 'cancelled';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('#$id', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppPalette.brownDark)),
                const Spacer(),
                StatusBadge(status),
              ],
            ),
            const SizedBox(height: 10),
            _InfoRow(icon: Icons.payments, label: 'Total', value: total),
            _InfoRow(icon: Icons.credit_card, label: 'Payment', value: payment),
            _InfoRow(icon: Icons.calendar_today, label: 'Date', value: date),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onViewDetails,
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('View Details'),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ),
                if (canUpdate) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isActing ? null : onUpdate,
                      icon: isActing
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.edit, size: 16),
                      label: const Text('Update'),
                      style: FilledButton.styleFrom(backgroundColor: AppPalette.brownDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppPalette.accentText),
          const SizedBox(width: 6),
          Text('$label: ', style: const TextStyle(color: AppPalette.accentText, fontSize: 13)),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
