import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../widgets/custom_button.dart';
import 'package:easy_localization/easy_localization.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey   = GlobalKey<FormState>();
  final _ageCtrl    = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  String? _gender;
  bool _editing = false;

  late AnimationController _avatarCtrl;
  late Animation<double>   _avatarScale;

  @override
  void initState() {
    super.initState();
    _avatarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _avatarScale = CurvedAnimation(
      parent: _avatarCtrl,
      curve: Curves.elasticOut,
    );
    _avatarCtrl.forward();
    _populate();
  }

  void _populate() {
    final profile = context.read<AuthProvider>().profile;
    if (profile != null) {
      _ageCtrl.text    = profile.age?.toString() ?? '';
      _weightCtrl.text = profile.weight?.toString() ?? '';
      // نحفظ الـ height كـ cm دائماً
      if (profile.height != null) {
        final h = profile.height!;
        // إذا أقل من 3 → أمتار، نحول لـ cm
        _heightCtrl.text = h < 3
            ? (h * 100).toStringAsFixed(0)
            : h.toStringAsFixed(0);
      }
      _gender = profile.gender;
    }
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _avatarCtrl.dispose();
    super.dispose();
  }

  // ── Height display helper ──────────────────────────────────────────────
  String _formatHeight(double? h) {
    if (h == null) return '—';
    if (h < 3) return '${(h * 100).toStringAsFixed(0)} ${'cm'.tr()}';
    return '${h.toStringAsFixed(0)} ${'cm'.tr()}';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth      = context.read<AuthProvider>();
    final hydration = context.read<HydrationProvider>();

    // نرسل الـ height بالـ cm مباشرة (Backend يحفظها كما هي)
    final heightVal = double.tryParse(_heightCtrl.text);

    final ok = await auth.updateProfile({
      'age':    int.tryParse(_ageCtrl.text),
      'weight': double.tryParse(_weightCtrl.text),
      'height': heightVal,
      'gender': _gender,
    });

    if (ok && mounted) {
      hydration.loadDashboard(profile: auth.profile);
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('profile_updated'.tr()),
          backgroundColor: AppColors.hydrated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'update_failed'.tr()),
          backgroundColor: AppColors.dehydrated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final auth       = context.watch<AuthProvider>();
    final profile    = auth.profile;
    final isComplete = profile?.isComplete == true;
    final isDark     = Theme.of(context).brightness == Brightness.dark;
    final primary    = AppColors.primaryOf(context);

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundOf(context),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_rounded,
                  color: AppColors.textPrimaryOf(context),
                  size: 20,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const SizedBox.shrink(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── HEADER ─────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'profile'.tr(),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(context),
                      letterSpacing: -0.5,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      if (_editing) {
                        setState(() => _editing = false);
                        _populate();
                      } else {
                        setState(() => _editing = true);
                      }
                    },
                    icon: Icon(
                      _editing ? Icons.close_rounded : Icons.edit_rounded,
                      size: 16,
                      color: _editing ? AppColors.dehydrated : primary,
                    ),
                    label: Text(
                      _editing ? 'cancel'.tr() : 'edit'.tr(),
                      style: TextStyle(
                        color: _editing ? AppColors.dehydrated : primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── AVATAR CARD ────────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [Color(0xFF0A3056), Color(0xFF0A84FF)]
                        : const [Color(0xFF7DD3F0), Color(0xFF50AFCC)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ScaleTransition(
                      scale: _avatarScale,
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.2),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 2.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            profile?.username.isNotEmpty == true
                                ? profile!.username[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      profile?.username ?? '—',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile?.email ?? '',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 16),

                    // Status chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isComplete
                            ? Colors.white.withValues(alpha: 0.2)
                            : AppColors.warning.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isComplete
                              ? Colors.white.withValues(alpha: 0.4)
                              : AppColors.warning.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isComplete
                                ? Icons.verified_rounded
                                : Icons.warning_rounded,
                            size: 14,
                            color: isComplete
                                ? Colors.white
                                : AppColors.warning,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isComplete
                                ? 'profile_complete'.tr()
                                : 'complete_your_profile'.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isComplete
                                  ? Colors.white
                                  : AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── STATS ROW ──────────────────────────────────────────────
              if (isComplete) ...[
                Row(
                  children: [
                    _StatChip(
                      label: 'age'.tr(),
                      value: '${profile!.age}${'years_short'.tr()}',
                      icon: Icons.cake_rounded,
                    ),
                    const SizedBox(width: 10),
                    _StatChip(
                      label: 'weight'.tr(),
                      value:
                          '${profile.weight?.toStringAsFixed(0)} ${'kg'.tr()}',
                      icon: Icons.monitor_weight_rounded,
                    ),
                    const SizedBox(width: 10),
                    _StatChip(
                      label: 'height'.tr(),
                      value: _formatHeight(profile.height),
                      icon: Icons.height_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],

              // ── PERSONAL INFO ──────────────────────────────────────────
              Text(
                'personal_info'.tr(),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 14),

              Form(
                key: _formKey,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.cardOf(context),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                        color: AppColors.borderOf(context), width: 0.5),
                  ),
                  child: Column(
                    children: [
                      _buildField(
                        ctrl: _ageCtrl,
                        label: 'age'.tr(),
                        icon: Icons.cake_rounded,
                        enabled: _editing,
                        keyboard: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.isEmpty) return null;
                          final val = int.tryParse(v);
                          if (val == null) return 'invalid_age'.tr();
                          if (val < 5 || val > 120) return 'age_must_be'.tr();
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        ctrl: _weightCtrl,
                        label: 'weight_kg'.tr(),
                        icon: Icons.monitor_weight_rounded,
                        enabled: _editing,
                        keyboard: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: (v) {
                          if (v == null || v.isEmpty) return null;
                          final val = double.tryParse(v);
                          if (val == null) return 'invalid_weight'.tr();
                          if (val < 20 || val > 300) {
                            return 'weight_range'.tr();
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        ctrl: _heightCtrl,
                        label: 'height_cm'.tr(),
                        hint: 'height_hint'.tr(),
                        icon: Icons.height_rounded,
                        enabled: _editing,
                        keyboard: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: (v) {
                          if (v == null || v.isEmpty) return null;
                          final val = double.tryParse(v);
                          if (val == null) return 'invalid_height'.tr();
                          if (val < 50 || val > 250) {
                            return 'enter_height_cm'.tr();
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Gender Dropdown
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: _editing
                              ? AppColors.surfaceOf(context)
                              : AppColors.surfaceOf(context)
                                  .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _editing
                                ? primary.withValues(alpha: 0.4)
                                : AppColors.borderOf(context),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _gender,
                            isExpanded: true,
                            dropdownColor: AppColors.cardOf(context),
                            hint: Row(
                              children: [
                                Icon(Icons.person_rounded,
                                    size: 18, color: primary),
                                const SizedBox(width: 12),
                                Text(
                                  'gender'.tr(),
                                  style: TextStyle(
                                    color: AppColors.textMutedOf(context),
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              color: AppColors.textPrimaryOf(context),
                              fontSize: 15,
                            ),
                            items: ['Male', 'Female'].map((g) {
                              final label = g == 'Male' ? 'gender_male'.tr() : 'gender_female'.tr();
                              return DropdownMenuItem(
                                value: g,
                                child: Row(
                                  children: [
                                    Icon(Icons.person_rounded,
                                        size: 18, color: primary),
                                    const SizedBox(width: 12),
                                    Text(label),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: _editing
                                ? (v) => setState(() => _gender = v)
                                : null,
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _editing
                                  ? primary
                                  : AppColors.textMutedOf(context),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── SAVE BUTTON ────────────────────────────────────────────
              if (_editing) ...[
                AppButton(
                  label: 'save_changes'.tr(),
                  icon: Icons.save_rounded,
                  isLoading: auth.isLoading,
                  onPressed: _save,
                ),
                const SizedBox(height: 14),
              ],

              // ── SIGN OUT ───────────────────────────────────────────────
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController ctrl,
    required String label,
    String? hint,
    required IconData icon,
    required bool enabled,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    final primary = AppColors.primaryOf(context);

    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      enabled: enabled,
      style: TextStyle(
        color: AppColors.textPrimaryOf(context),
        fontSize: 15,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(
          color: AppColors.textMutedOf(context).withValues(alpha: 0.5),
        ),
        labelStyle: TextStyle(
          color: AppColors.textMutedOf(context),
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: primary, size: 20),
        filled: enabled,
        fillColor: primary.withValues(alpha: 0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: AppColors.borderOf(context).withValues(alpha: 0.5),
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
              color: AppColors.dehydrated, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
              color: AppColors.dehydrated, width: 1.5),
        ),
      ),
      validator: validator,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// STAT CHIP
// ═══════════════════════════════════════════════════════════════════════════

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.borderOf(context),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: primary),
            const SizedBox(height: 4),
            Text(value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            Text(label,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textMutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}