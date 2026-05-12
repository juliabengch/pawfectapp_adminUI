import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/theme/app_palette.dart';
import 'package:pawfect_finds_mobile/src/features/admin/presentation/providers/admin_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};

  bool _requireEmailVerification = true;
  bool _maintenanceMode = false;
  bool _enableCod = true;
  bool _enableCard = true;
  bool _smtpTls = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      final s = ref.read(adminDashboardControllerProvider);
      if (!s.isLoading && s.settings.isEmpty) {
        ref.read(adminDashboardControllerProvider.notifier).loadInitial();
      }
    });
  }

  @override
  void dispose() {
    for (final c in _controllers.values) c.dispose();
    super.dispose();
  }

  TextEditingController _ctrl(String key, String defaultValue) =>
      _controllers.putIfAbsent(key, () => TextEditingController(text: defaultValue));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminDashboardControllerProvider);
    final settings = state.settings;

    if (state.isLoading) return const Center(child: CircularProgressIndicator());

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('System Settings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppPalette.brownDark)),
              Text('Configure global application options', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppPalette.accentText)),
            ],
          ),
          const SizedBox(height: 20),
          _SettingsSection(icon: Icons.settings, title: 'General', children: [
            _SettingsField(label: 'Site Name', controller: _ctrl('site_name', settings['site_name'] ?? 'Pawfect Finds'), hint: 'Your marketplace name'),
            _SettingsField(label: 'Support Email', controller: _ctrl('support_email', settings['support_email'] ?? ''), hint: 'support@example.com', keyboardType: TextInputType.emailAddress),
            _SettingsDropdown(label: 'Default Currency', value: settings['default_currency'] ?? 'PHP', items: const ['PHP', 'USD', 'EUR'], onChanged: (v) {}),
            _SettingsDropdown(label: 'Timezone', value: settings['timezone'] ?? 'Asia/Manila', items: const ['Asia/Manila', 'UTC', 'America/New_York', 'Europe/London'], onChanged: (v) {}),
          ]),
          const SizedBox(height: 16),
          _SettingsSection(icon: Icons.shield, title: 'Security', children: [
            _SettingsToggle(label: 'Require Email Verification', value: _requireEmailVerification, onChanged: (v) => setState(() => _requireEmailVerification = v)),
            _SettingsToggle(label: 'Maintenance Mode', value: _maintenanceMode, onChanged: (v) => setState(() => _maintenanceMode = v)),
            _SettingsField(label: 'Session Lifetime (minutes)', controller: _ctrl('session_lifetime', settings['session_lifetime'] ?? '60'), keyboardType: TextInputType.number),
            _SettingsField(label: 'Max Login Attempts', controller: _ctrl('max_login_attempts', settings['max_login_attempts'] ?? '5'), keyboardType: TextInputType.number),
          ]),
          const SizedBox(height: 16),
          _SettingsSection(icon: Icons.credit_card, title: 'Payments', children: [
            _SettingsToggle(label: 'Enable Cash on Delivery', value: _enableCod, onChanged: (v) => setState(() => _enableCod = v)),
            _SettingsToggle(label: 'Enable Card Payments', value: _enableCard, onChanged: (v) => setState(() => _enableCard = v)),
            _SettingsDropdown(label: 'Payment Provider', value: settings['payment_provider'] ?? 'paymongo', items: const ['paymongo', 'stripe', 'paypal'], onChanged: (v) {}),
            _SettingsField(label: 'Provider Public Key', controller: _ctrl('payment_public_key', settings['payment_public_key'] ?? ''), hint: 'pk_live_...'),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.orange.withAlpha(20), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.orange.withAlpha(60))),
              child: const Row(children: [Icon(Icons.lock, size: 16, color: Colors.orange), SizedBox(width: 8), Expanded(child: Text('Secret keys are managed via environment variables and are not shown here for security.', style: TextStyle(fontSize: 12, color: Colors.orange)))]),
            ),
          ]),
          const SizedBox(height: 16),
          _SettingsSection(icon: Icons.email, title: 'Email', children: [
            _SettingsField(label: 'SMTP Host', controller: _ctrl('smtp_host', settings['smtp_host'] ?? '')),
            _SettingsField(label: 'SMTP Port', controller: _ctrl('smtp_port', settings['smtp_port'] ?? '587'), keyboardType: TextInputType.number),
            _SettingsToggle(label: 'Use TLS', value: _smtpTls, onChanged: (v) => setState(() => _smtpTls = v)),
            _SettingsField(label: 'From Address', controller: _ctrl('email_from', settings['email_from'] ?? '')),
            _SettingsDropdown(label: 'Email Template Theme', value: settings['email_theme'] ?? 'default', items: const ['default', 'minimal', 'branded'], onChanged: (v) {}),
          ]),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: state.isActing ? null : _save,
                  icon: state.isActing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
                  label: const Text('Save Changes'),
                  style: FilledButton.styleFrom(backgroundColor: AppPalette.brownDark, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.undo),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppPalette.brownLight), padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ],
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(state.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final updated = {for (final e in _controllers.entries) e.key: e.value.text.trim()};
    ref.read(adminDashboardControllerProvider.notifier).updateSettings(updated);
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.icon, required this.title, required this.children});
  final IconData icon;
  final String title;
  final List<Widget> children;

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
            Row(children: [Icon(icon, color: AppPalette.brownDark, size: 18), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppPalette.brownDark))]),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SettingsField extends StatelessWidget {
  const _SettingsField({required this.label, required this.controller, this.hint, this.keyboardType});
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, hintText: hint, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
      ),
    );
  }
}

class _SettingsToggle extends StatelessWidget {
  const _SettingsToggle({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))), Switch(value: value, onChanged: onChanged, activeThumbColor: AppPalette.brownDark)]),
    );
  }
}

class _SettingsDropdown extends StatelessWidget {
  const _SettingsDropdown({required this.label, required this.value, required this.items, required this.onChanged});
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : items.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        initialValue: safeValue,
        decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      ),
    );
  }
}
