import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/analytics_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/audit_logs_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/orders_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/products_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/rider_requests_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/seller_requests_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/settings_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/screens/users_screen.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_drawer.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

// Route index constants
const _kDashboard = 0;
const _kUsers = 1;
const _kSellerRequests = 2;
const _kRiderRequests = 3;
const _kProducts = 4;
const _kOrders = 5;
const _kAnalytics = 6;
const _kAuditLogs = 7;
const _kSettings = 8;

const _kRouteIndex = {
  'dashboard': _kDashboard,
  'users': _kUsers,
  'seller_requests': _kSellerRequests,
  'rider_requests': _kRiderRequests,
  'products': _kProducts,
  'orders': _kOrders,
  'analytics': _kAnalytics,
  'audit_logs': _kAuditLogs,
  'settings': _kSettings,
};

const _kRouteTitles = [
  'Dashboard',
  'User Management',
  'Seller Requests',
  'Rider Requests',
  'Product Management',
  'Order Management',
  'Analytics',
  'Audit Logs',
  'System Settings',
];

const _kRouteKeys = [
  'dashboard',
  'users',
  'seller_requests',
  'rider_requests',
  'products',
  'orders',
  'analytics',
  'audit_logs',
  'settings',
];

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  int _currentIndex = _kDashboard;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(adminDashboardControllerProvider.notifier).loadInitial(),
    );
  }

  void _navigate(String route) {
    final idx = _kRouteIndex[route];
    if (idx != null) setState(() => _currentIndex = idx);
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case _kUsers:
        return const UsersScreen();
      case _kSellerRequests:
        return const SellerRequestsScreen();
      case _kRiderRequests:
        return const RiderRequestsScreen();
      case _kProducts:
        return const ProductsScreen();
      case _kOrders:
        return const OrdersScreen();
      case _kAnalytics:
        return const AnalyticsScreen();
      case _kAuditLogs:
        return const AuditLogsScreen();
      case _kSettings:
        return const SettingsScreen();
      default:
        return _DashboardBody(onNavigate: _navigate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = _kRouteKeys[_currentIndex];
    final title = _kRouteTitles[_currentIndex];

    return Scaffold(
      backgroundColor: AppPalette.beigeBackground,
      drawer: AdminDrawer(currentRoute: currentRoute, onNavigate: _navigate),
      appBar: AppBar(
        backgroundColor: AppPalette.white,
        elevation: 1,
        title: Text(
          title,
          style: const TextStyle(
            color: AppPalette.brownDark,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: const IconThemeData(color: AppPalette.brownDark),
        actions: [
          if (_currentIndex != _kAnalytics)
            IconButton(
              icon: const Icon(Icons.bar_chart),
              tooltip: 'Analytics',
              onPressed: () => _navigate('analytics'),
            ),
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {},
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}

// ── Dashboard body (index 0) ──────────────────────────────────────────────────

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.onNavigate});

  final void Function(String) onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminDashboardControllerProvider);
    final dashboard = state.dashboard;

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(adminDashboardControllerProvider.notifier).loadInitial(),
      child: state.isLoading && dashboard.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildStatCards(context, dashboard),
                const SizedBox(height: 20),
                _buildRevenueCard(context, dashboard),
                const SizedBox(height: 20),
                _buildQuickActions(context),
                const SizedBox(height: 20),
                _buildSystemStatus(context, dashboard),
                const SizedBox(height: 20),
                _buildRecentActivity(context, state),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    state.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back, Admin!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppPalette.brownDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Here\'s what\'s happening today',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText),
              ),
            ],
          ),
        ),
        CircleAvatar(
          radius: 26,
          backgroundColor: AppPalette.brownLight,
          child: const Icon(
            Icons.admin_panel_settings,
            color: AppPalette.brownDark,
            size: 26,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCards(BuildContext context, Map<String, dynamic> dashboard) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        AdminStatCard(
          label: 'Total Users',
          value: '${_nested(dashboard, 'users', 'total')}',
          icon: Icons.people,
          color: AppPalette.tan,
        ),
        AdminStatCard(
          label: 'Active Sellers',
          value: '${_nested(dashboard, 'users', 'sellers') as int? ?? 0}',
          icon: Icons.storefront,
          color: AppPalette.brownLight.withAlpha(120),
        ),
        AdminStatCard(
          label: 'Pending Requests',
          value:
              '${_nestedInt(dashboard, 'pending', 'seller_requests') + _nestedInt(dashboard, 'pending', 'rider_requests')}',
          icon: Icons.pending_actions,
          color: AppPalette.tan.withAlpha(180),
        ),
        AdminStatCard(
          label: 'Total Orders',
          value: '${_nestedInt(dashboard, 'orders', 'total')}',
          icon: Icons.shopping_bag,
          color: AppPalette.beigeBackground,
        ),
      ],
    );
  }

  Widget _buildRevenueCard(
    BuildContext context,
    Map<String, dynamic> dashboard,
  ) {
    final revenue = _nestedDouble(dashboard, 'orders', 'revenue');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.brownDark,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.show_chart, color: AppPalette.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Revenue Trends (Last 30 Days)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppPalette.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'PHP ${revenue.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AppPalette.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Total revenue from all orders',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.white60),
          ),
          const SizedBox(height: 20),
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text(
                'Revenue Chart',
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionTitle('Quick Actions'),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.8,
          children: [
            _QuickActionButton(
              icon: Icons.storefront,
              label: 'Seller Requests',
              onTap: () => onNavigate('seller_requests'),
            ),
            _QuickActionButton(
              icon: Icons.people,
              label: 'Manage Users',
              onTap: () => onNavigate('users'),
            ),
            _QuickActionButton(
              icon: Icons.inventory_2,
              label: 'Manage Products',
              onTap: () => onNavigate('products'),
            ),
            _QuickActionButton(
              icon: Icons.shopping_cart,
              label: 'Manage Orders',
              onTap: () => onNavigate('orders'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSystemStatus(
    BuildContext context,
    Map<String, dynamic> dashboard,
  ) {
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
                const Icon(Icons.dns, color: AppPalette.brownDark, size: 18),
                const SizedBox(width: 8),
                Text(
                  'System Status',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _StatusRow(label: 'Server Status', value: 'Online', isGreen: true),
            _StatusRow(label: 'Database', value: 'Connected', isGreen: true),
            _StatusRow(
              label: 'Pending Orders',
              value: '${_nestedInt(dashboard, 'orders', 'pending')}',
            ),
            _StatusRow(
              label: 'Pending Seller Req.',
              value: '${_nestedInt(dashboard, 'pending', 'seller_requests')}',
            ),
            _StatusRow(
              label: 'Pending Rider Req.',
              value: '${_nestedInt(dashboard, 'pending', 'rider_requests')}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivity(BuildContext context, AdminDashboardState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminSectionTitle(
          'Recent Activity',
          trailing: TextButton(
            onPressed: () => onNavigate('audit_logs'),
            child: const Text('View Logs'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
          child: Column(
            children: [
              if (state.sellerRequests.isNotEmpty)
                ...state.sellerRequests
                    .take(2)
                    .map(
                      (r) => _ActivityTile(
                        icon: Icons.storefront,
                        title:
                            'Seller request: ${r['business_name'] ?? r['applicant_name'] ?? 'Unknown'}',
                        subtitle: 'Status: ${r['status'] ?? 'pending'}',
                      ),
                    ),
              if (state.riderRequests.isNotEmpty)
                ...state.riderRequests
                    .take(2)
                    .map(
                      (r) => _ActivityTile(
                        icon: Icons.delivery_dining,
                        title:
                            'Rider request: ${r['applicant_name'] ?? 'Unknown'}',
                        subtitle: 'Vehicle: ${r['vehicle_type'] ?? 'N/A'}',
                      ),
                    ),
              if (state.sellerRequests.isEmpty && state.riderRequests.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No recent activity',
                    style: TextStyle(color: AppPalette.accentText),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  int _nestedInt(Map<String, dynamic> data, String k1, String k2) {
    final v = data[k1];
    if (v is Map<String, dynamic>) return (v[k2] as num?)?.toInt() ?? 0;
    return 0;
  }

  dynamic _nested(Map<String, dynamic> data, String k1, String k2) {
    final v = data[k1];
    if (v is Map<String, dynamic>) return v[k2];
    return 0;
  }

  double _nestedDouble(Map<String, dynamic> data, String k1, String k2) {
    final v = data[k1];
    if (v is Map<String, dynamic>) return (v[k2] as num?)?.toDouble() ?? 0;
    return 0;
  }
}

// ── Supporting Widgets ────────────────────────────────────────────────────────

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppPalette.brownDark,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: AppPalette.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppPalette.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    this.isGreen = false,
  });

  final String label;
  final String value;
  final bool isGreen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppPalette.accentText,
                fontSize: 14,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              if (isGreen) ...[
                const SizedBox(width: 6),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppPalette.tan,
        child: Icon(icon, color: AppPalette.brownDark, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: AppPalette.accentText),
      ),
    );
  }
}
