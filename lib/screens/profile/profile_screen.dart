import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/app_widgets.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends StatelessWidget {
  final bool embedded;
  const ProfileScreen({super.key, this.embedded = false});

  Future<void> _showEditDisplayNameDialog(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final controller = TextEditingController(
      text: auth.user?.displayName ?? '',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          bool saving = false;
          return AlertDialog(
            icon: const Icon(Icons.edit_outlined),
            title: const Text('Edit Display Name'),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Display Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    // ignore: dead_code
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => saving = true);
                        final success = await auth.updateDisplayName(
                          controller.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!success && ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                auth.errorMessage ?? 'Failed to update name',
                              ),
                            ),
                          );
                        } else if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Display name updated'),
                            ),
                          );
                        }
                      },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showChangePasswordDialog(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          bool saving = false;
          bool obscure = true;
          return AlertDialog(
            icon: const Icon(Icons.lock_outline_rounded),
            title: const Text('Change Password'),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: currentController,
                    obscureText: obscure,
                    decoration: const InputDecoration(
                      labelText: 'Current Password',
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newController,
                    obscureText: obscure,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Minimum 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmController,
                    obscureText: obscure,
                    decoration: const InputDecoration(
                      labelText: 'Confirm New Password',
                    ),
                    validator: (v) => v != newController.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Show passwords'),
                    value: !obscure,
                    onChanged: (v) =>
                        setDialogState(() => obscure = !(v ?? false)),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    // ignore: dead_code
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => saving = true);
                        final success = await auth.changePassword(
                          currentController.text,
                          newController.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (!success && ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                auth.errorMessage ??
                                    'Failed to change password',
                              ),
                            ),
                          );
                        } else if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Password updated')),
                          );
                        }
                      },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final t = Theme.of(context);
    final scheme = t.colorScheme;
    final user = auth.user;
    final name = (user?.displayName ?? '').trim();
    final initial = name.isNotEmpty
        ? name[0].toUpperCase()
        : ((user?.email ?? '').isNotEmpty ? user!.email[0].toUpperCase() : '?');

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // ---- Identity card ----
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, scheme.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.28),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: scheme.primaryContainer,
                    backgroundImage: user?.photoUrl != null
                        ? NetworkImage(user!.photoUrl!)
                        : null,
                    child: user?.photoUrl == null
                        ? Text(
                            initial,
                            style: t.textTheme.headlineMedium?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name.isEmpty ? 'Your account' : name,
                  textAlign: TextAlign.center,
                  style: t.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? '',
                  textAlign: TextAlign.center,
                  style: t.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ---- Account ----
          const FormSectionLabel('Account'),
          Card(
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.edit_outlined,
                  title: 'Edit Display Name',
                  onTap: () => _showEditDisplayNameDialog(context, auth),
                ),
                const Divider(height: 1, indent: 64),
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Change Password',
                  onTap: () => _showChangePasswordDialog(context, auth),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ---- Appearance ----
          const FormSectionLabel('Appearance'),
          Card(
            child: SwitchListTile(
              secondary: const IconBadge(
                icon: Icons.dark_mode_outlined,
                color: Colors.indigo,
                size: 40,
              ),
              title: const Text('Dark Mode'),
              value: theme.themeMode == ThemeMode.dark,
              onChanged: (v) => theme.toggleTheme(v),
            ),
          ),
          const SizedBox(height: 20),

          // ---- Session ----
          Card(
            child: _SettingsTile(
              icon: Icons.logout_rounded,
              title: 'Logout',
              color: scheme.error,
              showChevron: false,
              onTap: () async {
                final ok = await showConfirmDialog(
                  context,
                  icon: Icons.logout_rounded,
                  title: 'Logout',
                  message: 'Are you sure you want to log out?',
                  confirmLabel: 'Logout',
                  destructive: true,
                );
                if (ok) auth.signOut();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return ListTile(
      leading: IconBadge(icon: icon, color: c, size: 40),
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: showChevron
          ? Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant)
          : null,
      onTap: onTap,
    );
  }
}
