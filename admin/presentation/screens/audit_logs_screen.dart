import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/widgets/admin_widgets.dart';

class AuditLogsScreen extends ConsumerStatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  ConsumerState<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends ConsumerState<AuditLogsScreen> {
  String _actionFilter = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;

  List<Map<String, dynamic>> get _filtered {
    return _placeholderLogs.where((log) {
      final action = log['action'] as String;
      return _actionFilter.isEmpty || action.toLowerCase().contains(_actionFilter.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Audit Logs', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
            Text('Track all admin actions and system events', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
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
                Row(children: [const Icon(Icons.filter_list, color: AppPalette.brownDark, size: 18), const SizedBox(width: 8), Text('Filter Logs', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))]),
                const SizedBox(height: 12),
                AdminSearchBar(hint: 'Action (e.g. APPROVE, REJECT, UPDATE)...', onChanged: (v) => setState(() => _actionFilter = v)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(context: context, initialDate: _dateFrom ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
                          if (picked != null) setState(() => _dateFrom = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_dateFrom == null ? 'From Date' : '${_dateFrom!.year}-${_dateFrom!.month.toString().padLeft(2, '0')}-${_dateFrom!.day.toString().padLeft(2, '0')}'),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(context: context, initialDate: _dateTo ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
                          if (picked != null) setState(() => _dateTo = picked);
                        },
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_dateTo == null ? 'To Date' : '${_dateTo!.year}-${_dateTo!.month.toString().padLeft(2, '0')}-${_dateTo!.day.toString().padLeft(2, '0')}'),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      ),
                    ),
                  ],
                ),
                if (_actionFilter.isNotEmpty || _dateFrom != null || _dateTo != null) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => setState(() { _actionFilter = ''; _dateFrom = null; _dateTo = null; }),
                    icon: const Icon(Icons.clear, size: 16),
                    label: const Text('Clear Filters'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const AdminEmptyState(icon: Icons.article, message: 'No audit logs match your current filters.')
        else
          ...filtered.map((log) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _LogCard(log: log))),
        const SizedBox(height: 24),
      ],
    );
  }
}

const _placeholderLogs = [
  {'action': 'APPROVE_SELLER', 'user': 'admin', 'details': 'Approved seller request for Pet Haven (ID: 12)', 'time': 'May 4, 2026 at 10:30 AM', 'ip': '192.168.1.1'},
  {'action': 'REJECT_RIDER', 'user': 'admin', 'details': 'Rejected rider application for Juan D. — incomplete documents', 'time': 'May 4, 2026 at 09:15 AM', 'ip': '192.168.1.1'},
  {'action': 'UPDATE_USER_STATUS', 'user': 'admin', 'details': 'Set user maria@email.com status to inactive', 'time': 'May 3, 2026 at 04:45 PM', 'ip': '192.168.1.2'},
  {'action': 'BULK_DEACTIVATE_PRODUCTS', 'user': 'admin', 'details': 'Deactivated 5 products (IDs: 23, 24, 25, 26, 27)', 'time': 'May 3, 2026 at 02:00 PM', 'ip': '192.168.1.1'},
  {'action': 'UPDATE_SETTINGS', 'user': 'admin', 'details': 'Updated system settings: site_name, support_email', 'time': 'May 2, 2026 at 11:00 AM', 'ip': '192.168.1.3'},
  {'action': 'APPROVE_RIDER', 'user': 'admin', 'details': 'Approved rider application for Pedro S.', 'time': 'May 1, 2026 at 03:20 PM', 'ip': '192.168.1.1'},
];

class _LogCard extends StatelessWidget {
  const _LogCard({required this.log});
  final Map<String, dynamic> log;

  Color _badgeColor(String action) {
    if (action.contains('APPROVE')) return Colors.green;
    if (action.contains('REJECT')) return Colors.red;
    if (action.contains('UPDATE')) return Colors.blue;
    if (action.contains('BULK')) return Colors.orange;
    return AppPalette.brownPrimary;
  }

  @override
  Widget build(BuildContext context) {
    final action = log['action'] as String;
    final color = _badgeColor(action);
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
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(8)), child: Text(action.replaceAll('_', ' '), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12))),
                const Spacer(),
                Row(children: [const Icon(Icons.access_time, size: 13, color: AppPalette.accentText), const SizedBox(width: 4), Text(log['time'] as String, style: const TextStyle(color: AppPalette.accentText, fontSize: 12))]),
              ],
            ),
            const SizedBox(height: 10),
            Row(children: [
              CircleAvatar(radius: 16, backgroundColor: AppPalette.tan, child: Text((log['user'] as String)[0].toUpperCase(), style: const TextStyle(color: AppPalette.brownDark, fontWeight: FontWeight.w700, fontSize: 13))),
              const SizedBox(width: 8),
              Text('@${log['user']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ]),
            const SizedBox(height: 10),
            Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppPalette.beigeBackground, borderRadius: BorderRadius.circular(10)), child: Text(log['details'] as String, style: const TextStyle(fontSize: 13, color: AppPalette.brownDark))),
            const SizedBox(height: 8),
            Row(children: [const Icon(Icons.wifi, size: 13, color: AppPalette.accentText), const SizedBox(width: 4), Text(log['ip'] as String, style: const TextStyle(color: AppPalette.accentText, fontSize: 12))]),
          ],
        ),
      ),
    );
  }
}
