import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  String _search = '';
  String _roleFilter = 'All';
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      final s = ref.read(adminDashboardControllerProvider);
      if (!s.isLoading && s.users.isEmpty) {
        ref.read(adminDashboardControllerProvider.notifier).loadInitial();
      }
    });
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> users) {
    return users.where((u) {
      final email = u['email']?.toString().toLowerCase() ?? '';
      final role = u['role']?.toString().toLowerCase() ?? '';
      final status = u['status']?.toString().toLowerCase() ?? '';
      final q = _search.toLowerCase();
      final matchQ = q.isEmpty || email.contains(q) || role.contains(q);
      final matchRole = _roleFilter == 'All' || role == _roleFilter.toLowerCase();
      final matchStatus = _statusFilter == 'All' || status == _statusFilter.toLowerCase();
      return matchQ && matchRole && matchStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminDashboardControllerProvider);
    final users = state.users;
    final filtered = _filtered(users);

    final totalUsers = users.length;
    final activeUsers = users.where((u) => u['status']?.toString().toLowerCase() == 'active').length;
    final inactiveUsers = totalUsers - activeUsers;
    final adminUsers = users.where((u) => u['role']?.toString().toLowerCase() == 'admin').length;

    final roles = <String>{'All', ...users.map((u) => _capitalize(u['role']?.toString() ?? ''))};
    final statuses = <String>{'All', ...users.map((u) => _capitalize(u['status']?.toString() ?? ''))};

    return RefreshIndicator(
      onRefresh: () => ref.read(adminDashboardControllerProvider.notifier).loadInitial(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('User Management', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
              Text('Manage all users and their accounts', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              AdminStatCard(label: 'Total Users', value: '$totalUsers', icon: Icons.people, color: AppPalette.tan),
              AdminStatCard(label: 'Active', value: '$activeUsers', icon: Icons.check_circle, color: AppPalette.brownLight.withAlpha(100)),
              AdminStatCard(label: 'Inactive', value: '$inactiveUsers', icon: Icons.block, color: AppPalette.beigeBackground),
              AdminStatCard(label: 'Admins', value: '$adminUsers', icon: Icons.admin_panel_settings, color: AppPalette.brownLight.withAlpha(80)),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Search & Filters', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  AdminSearchBar(hint: 'Search users by email or role...', onChanged: (v) => setState(() => _search = v)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DropdownFilter(label: 'Role', value: _roleFilter, items: roles.toList(), onChanged: (v) => setState(() => _roleFilter = v)),
                      _DropdownFilter(label: 'Status', value: _statusFilter, items: statuses.toList(), onChanged: (v) => setState(() => _statusFilter = v)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const AdminSectionTitle('Users'),
          const SizedBox(height: 12),
          if (state.isLoading && users.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (filtered.isEmpty)
            const AdminEmptyState(icon: Icons.people_outline, message: 'No users match the current filters.')
          else
            ...filtered.map((u) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _UserCard(
                    user: u,
                    onStatusChange: (id, status) => ref
                        .read(adminDashboardControllerProvider.notifier)
                        .updateUserStatus(userId: id, status: status),
                    onViewDetails: () => _showUserDetails(context, u),
                  ),
                )),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(state.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
    );
  }

  void _showUserDetails(BuildContext context, Map<String, dynamic> user) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _UserDetailsSheet(user: user),
    );
  }

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ── User Details Bottom Sheet ─────────────────────────────────────────────────

class _UserDetailsSheet extends StatelessWidget {
  const _UserDetailsSheet({required this.user});
  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    final email = user['email']?.toString() ?? 'Unknown';
    final role = user['role']?.toString() ?? 'unknown';
    final status = user['status']?.toString() ?? 'unknown';
    final id = user['id']?.toString() ?? '-';
    final displayName = email.contains('@') ? email.split('@')[0] : email;

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppPalette.brownLight, borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppPalette.tan,
                child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : '?', style: const TextStyle(color: AppPalette.brownDark, fontWeight: FontWeight.w800, fontSize: 24)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppPalette.brownDark)),
                    Text(email, style: const TextStyle(color: AppPalette.accentText, fontSize: 13)),
                  ],
                ),
              ),
              StatusBadge(status),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          _DetailRow(label: 'User ID', value: id),
          _DetailRow(label: 'Email', value: email),
          _DetailRow(label: 'Role', value: role[0].toUpperCase() + role.substring(1)),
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(color: AppPalette.accentText, fontSize: 14))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppPalette.brownDark))),
        ],
      ),
    );
  }
}

// ── Dropdown Filter ───────────────────────────────────────────────────────────

class _DropdownFilter extends StatelessWidget {
  const _DropdownFilter({required this.label, required this.value, required this.items, required this.onChanged});
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String>(
        initialValue: items.contains(value) ? value : items.first,
        decoration: InputDecoration(labelText: label, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      ),
    );
  }
}

// ── User Card ─────────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.onStatusChange, required this.onViewDetails});
  final Map<String, dynamic> user;
  final void Function(dynamic userId, String status) onStatusChange;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final email = user['email']?.toString() ?? 'Unknown';
    final role = user['role']?.toString() ?? 'unknown';
    final status = user['status']?.toString() ?? 'unknown';
    final displayName = email.contains('@') ? email.split('@')[0] : email;
    final isActive = status.toLowerCase() == 'active';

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
                CircleAvatar(
                  backgroundColor: AppPalette.tan,
                  child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : '?', style: const TextStyle(color: AppPalette.brownDark, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      Text(email, style: const TextStyle(color: AppPalette.accentText, fontSize: 12)),
                    ],
                  ),
                ),
                StatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _InfoChip(icon: Icons.person, label: role[0].toUpperCase() + role.substring(1)),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: onViewDetails,
                  icon: const Icon(Icons.visibility, size: 15),
                  label: const Text('View', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  onSelected: (v) => onStatusChange(user['id'], v),
                  itemBuilder: (_) => [
                    if (!isActive) const PopupMenuItem(value: 'active', child: Text('Set Active')),
                    if (isActive) const PopupMenuItem(value: 'inactive', child: Text('Set Inactive')),
                    const PopupMenuItem(value: 'banned', child: Text('Ban User')),
                  ],
                  child: OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.more_horiz, size: 15),
                    label: const Text('Actions', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppPalette.brownLight.withAlpha(60), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppPalette.brownDark),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: AppPalette.brownDark, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
