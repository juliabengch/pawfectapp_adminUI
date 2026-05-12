import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

class RiderRequestsScreen extends ConsumerStatefulWidget {
  const RiderRequestsScreen({super.key});

  @override
  ConsumerState<RiderRequestsScreen> createState() => _RiderRequestsScreenState();
}

class _RiderRequestsScreenState extends ConsumerState<RiderRequestsScreen> {
  String _filter = 'Pending';
  String _search = '';

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      final s = ref.read(adminDashboardControllerProvider);
      if (!s.isLoading && s.riderRequests.isEmpty) {
        ref.read(adminDashboardControllerProvider.notifier).loadInitial();
      }
    });
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> requests) {
    return requests.where((r) {
      final status = r['status']?.toString().toLowerCase() ?? '';
      final name = (r['applicant_name'] ?? '').toString().toLowerCase();
      final matchFilter = _filter == 'All' || status == _filter.toLowerCase();
      final matchSearch = _search.isEmpty || name.contains(_search.toLowerCase());
      return matchFilter && matchSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminDashboardControllerProvider);
    final requests = state.riderRequests;
    final filtered = _filtered(requests);

    final pendingCount = requests.where((r) => r['status'] == 'pending').length;
    final approvedCount = requests.where((r) => r['status'] == 'approved').length;
    final rejectedCount = requests.where((r) => r['status'] == 'rejected').length;

    return RefreshIndicator(
      onRefresh: () => ref.read(adminDashboardControllerProvider.notifier).loadInitial(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppPalette.brownLight.withAlpha(60), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.delivery_dining, color: AppPalette.brownDark, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rider Requests', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
                    Text('Review and approve rider applications', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                AdminFilterChip(label: 'Pending ($pendingCount)', isSelected: _filter == 'Pending', onTap: () => setState(() => _filter = 'Pending')),
                const SizedBox(width: 8),
                AdminFilterChip(label: 'Approved ($approvedCount)', isSelected: _filter == 'Approved', onTap: () => setState(() => _filter = 'Approved')),
                const SizedBox(width: 8),
                AdminFilterChip(label: 'Rejected ($rejectedCount)', isSelected: _filter == 'Rejected', onTap: () => setState(() => _filter = 'Rejected')),
                const SizedBox(width: 8),
                AdminFilterChip(label: 'All (${requests.length})', isSelected: _filter == 'All', onTap: () => setState(() => _filter = 'All')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AdminSearchBar(hint: 'Search by applicant name...', onChanged: (v) => setState(() => _search = v)),
          const SizedBox(height: 20),
          if (state.isLoading && requests.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (filtered.isEmpty)
            const AdminEmptyState(icon: Icons.delivery_dining, message: 'No rider requests match the current filter.')
          else
            ...filtered.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RiderRequestCard(
                    request: r,
                    isActing: state.isActing,
                    onApprove: () => _approve(r),
                    onReject: () => _showRejectDialog(r),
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

  void _approve(Map<String, dynamic> r) {
    ref.read(adminDashboardControllerProvider.notifier).approveRiderRequest(r['id']);
  }

  void _showRejectDialog(Map<String, dynamic> r) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Rider Request'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Reason for rejection (required)...', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              ref.read(adminDashboardControllerProvider.notifier)
                  .rejectRiderRequest(requestId: r['id'], notes: controller.text.trim());
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}

class _RiderRequestCard extends StatelessWidget {
  const _RiderRequestCard({required this.request, required this.isActing, required this.onApprove, required this.onReject});

  final Map<String, dynamic> request;
  final bool isActing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final name = request['applicant_name']?.toString() ?? 'Unknown';
    final vehicle = request['vehicle_type']?.toString() ?? 'N/A';
    final status = request['status']?.toString() ?? 'pending';
    final isPending = status.toLowerCase() == 'pending';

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
                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'R', style: const TextStyle(color: AppPalette.brownDark, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      Row(
                        children: [
                          const Icon(Icons.two_wheeler, size: 14, color: AppPalette.accentText),
                          const SizedBox(width: 4),
                          Text(vehicle.replaceAll('_', ' '), style: const TextStyle(color: AppPalette.accentText, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                StatusBadge(status),
              ],
            ),
            if (isPending) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isActing ? null : onReject,
                      icon: const Icon(Icons.close, size: 16, color: Colors.red),
                      label: const Text('Reject', style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isActing ? null : onApprove,
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Approve'),
                      style: FilledButton.styleFrom(backgroundColor: AppPalette.brownDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
