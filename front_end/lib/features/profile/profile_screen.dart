import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../widgets/custom_button.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  String? _gender;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _populate();
  }

  void _populate() {
    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      _ageCtrl.text = profile.age?.toString() ?? '';
      _weightCtrl.text = profile.weight?.toString() ?? '';
      _heightCtrl.text = profile.height?.toString() ?? '';
      _gender = profile.gender;
    }
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile({
      'age': int.tryParse(_ageCtrl.text),
      'weight': double.tryParse(_weightCtrl.text),
      'height': double.tryParse(_heightCtrl.text),
      'gender': _gender,
    });
    if (ok && mounted) {
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Profile updated ✅'),
        backgroundColor: AppColors.hydrated,
      ));
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(auth.error ?? 'Update failed'),
        backgroundColor: AppColors.dehydrated,
      ));
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Log Out',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Are you sure you want to sign out?',
            style: TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textMuted))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sign Out',
                  style: TextStyle(color: AppColors.dehydrated))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      final nav = Navigator.of(context);
      await context.read<AuthProvider>().logout();
      nav.pushReplacementNamed('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () {
              if (_editing) {
                setState(() => _editing = false);
                _populate();
              } else {
                setState(() => _editing = true);
              }
            },
            child: Text(
              _editing ? 'Cancel' : 'Edit',
              style: const TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── AVATAR ────────────────────────────────────────────────────────
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Text(
                  profile?.username.isNotEmpty == true
                      ? profile!.username[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              profile?.username ?? '—',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              profile?.email ?? '',
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 13),
            ),

            const SizedBox(height: 28),

            // ── PROFILE STATUS CHIPS ─────────────────────────────────────────
            if (profile?.isComplete == false)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_rounded,
                        color: AppColors.warning, size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Complete your profile to enable AI analysis.',
                        style: TextStyle(
                            color: AppColors.warning, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 20),

            // ── FORM ──────────────────────────────────────────────────────────
            Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildField(
                    ctrl: _ageCtrl,
                    label: 'Age',
                    icon: Icons.cake_rounded,
                    enabled: _editing,
                    keyboard: TextInputType.number,
                    validator: (v) => v == null || v.isEmpty
                        ? null
                        : (int.tryParse(v) == null ? 'Invalid age' : null),
                  ),
                  const SizedBox(height: 14),
                  _buildField(
                    ctrl: _weightCtrl,
                    label: 'Weight (kg)',
                    icon: Icons.monitor_weight_rounded,
                    enabled: _editing,
                    keyboard: const TextInputType.numberWithOptions(
                        decimal: true),
                  ),
                  const SizedBox(height: 14),
                  _buildField(
                    ctrl: _heightCtrl,
                    label: 'Height (cm)',
                    icon: Icons.height_rounded,
                    enabled: _editing,
                    keyboard: const TextInputType.numberWithOptions(
                        decimal: true),
                  ),
                  const SizedBox(height: 14),

                  // Gender picker
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _gender,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        hint: const Text('Gender',
                            style: TextStyle(color: AppColors.textMuted)),
                        style:
                            const TextStyle(color: AppColors.textPrimary),
                        items: const [
                          DropdownMenuItem(
                              value: 'Male', child: Text('Male')),
                          DropdownMenuItem(
                              value: 'Female', child: Text('Female')),
                        ],
                        onChanged: _editing
                            ? (v) => setState(() => _gender = v)
                            : null,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: _editing
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            if (_editing)
              AppButton(
                label: 'Save Profile',
                icon: Icons.save_rounded,
                isLoading: auth.isLoading,
                onPressed: _save,
              ),

            const SizedBox(height: 16),

            AppButton(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              color: AppColors.dehydrated,
              onPressed: _logout,
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    required bool enabled,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      enabled: enabled,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: Icon(icon, color: AppColors.primary),
      ),
      validator: validator,
    );
  }
}
