import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/auth/presentation/providers/auth_providers.dart';

class AdminDrawer extends ConsumerWidget {
  const AdminDrawer({super.key, this.currentRoute, this.onNavigate});

  final String? currentRoute;
  final void Function(String route)? onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: AppPalette.brownDark),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Icon(Icons.pets, color: AppPalette.white, size: 36),
                  SizedBox(height: 10),
                  Text(
                    'Admin Panel',
                    style: TextStyle(
                      color: AppPalette.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Manage all operations',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _NavItem(icon: Icons.dashboard, label: 'Dashboard', route: 'dashboard', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.people, label: 'Users', route: 'users', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.storefront, label: 'Seller Requests', route: 'seller_requests', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.delivery_dining, label: 'Rider Requests', route: 'rider_requests', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.inventory_2, label: 'Products', route: 'products', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.shopping_cart, label: 'Orders', route: 'orders', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.bar_chart, label: 'Analytics', route: 'analytics', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.article, label: 'Audit Logs', route: 'audit_logs', currentRoute: currentRoute, onNavigate: onNavigate),
                  _NavItem(icon: Icons.settings, label: 'Settings', route: 'settings', currentRoute: currentRoute, onNavigate: onNavigate),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                ref.read(authSessionControllerProvider.notifier).logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
    this.currentRoute,
    this.onNavigate,
  });

  final IconData icon;
  final String label;
  final String route;
  final String? currentRoute;
  final void Function(String)? onNavigate;

  @override
  Widget build(BuildContext context) {
    final isActive = currentRoute == route;
    return ListTile(
      leading: Icon(
        icon,
        color: isActive ? AppPalette.brownPrimary : AppPalette.brownDark,
        size: 22,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          color: isActive ? AppPalette.brownPrimary : null,
          fontSize: 14,
        ),
      ),
      selected: isActive,
      selectedTileColor: AppPalette.brownLight.withAlpha(40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      onTap: () {
        Navigator.pop(context);
        onNavigate?.call(route);
      },
    );
  }
}
