import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/providers/hydration_provider.dart';
import 'package:easy_localization/easy_localization.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _dehydrationAlerts = true;
  bool _sessionReminders  = true;
  bool _dailyGoalAlerts   = true;

  Future<void> _logout() async {
    final surfaceColor = AppColors.surfaceOf(context);
    final textPrimary  = AppColors.textPrimaryOf(context);
    final textMuted    = AppColors.textMutedOf(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: surfaceColor,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('sign_out'.tr(),
            style: TextStyle(
                color: textPrimary, fontWeight: FontWeight.w700)),
        content: Text(
          'sign_out_confirm'.tr(),
          style: TextStyle(color: textMuted, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('btn_cancel'.tr(),
                style: TextStyle(color: textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('sign_out'.tr(),
                style: TextStyle(
                    color: AppColors.dehydrated,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final nav = Navigator.of(context);
      // ✅ صفّر HydrationProvider
      context.read<HydrationProvider>().clearAll();
      await context.read<AuthProvider>().logout();
      nav.pushReplacementNamed('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth    = context.watch<AuthProvider>();
    final theme   = context.watch<ThemeProvider>();
    final primary = AppColors.primaryOf(context);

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
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [

          // ── 1. APPEARANCE ───────────────────────────────────────────────
          _Section(
            title: 'appearance'.tr(),
            icon: Icons.palette_rounded,
            children: [
              _SwitchTile(
                leading: Icon(
                  theme.isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: primary,
                  size: 22,
                ),
                label: 'dark_mode'.tr(),
                subtitle: theme.isDark
                    ? 'dark_mode_on'.tr()
                    : 'dark_mode_off'.tr(),
                value: theme.isDark,
                activeColor: primary,
                onChanged: (_) => theme.toggle(),
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              _LanguageTile(
                currentLang: context.locale.languageCode,
                onChanged: (val) {
                  if (val != null) context.setLocale(Locale(val));
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── 2. NOTIFICATIONS ────────────────────────────────────────────
          _Section(
            title: 'notifications'.tr(),
            icon: Icons.notifications_rounded,
            children: [
              _NotificationInfoBanner(),
              _SwitchTile(
                leading: const Icon(Icons.water_drop_rounded,
                    color: AppColors.dehydrated, size: 22),
                label: 'notif_dehydration'.tr(),
                subtitle: 'notif_dehydration_sub'.tr(),
                value: _dehydrationAlerts,
                activeColor: AppColors.dehydrated,
                onChanged: (v) =>
                    setState(() => _dehydrationAlerts = v),
              ),
              Divider(
                  height: 1, color: AppColors.borderOf(context)),
              _SwitchTile(
                leading: Icon(Icons.timer_rounded,
                    color: primary, size: 22),
                label: 'notif_reminders'.tr(),
                subtitle: 'notif_reminders_sub'.tr(),
                value: _sessionReminders,
                activeColor: primary,
                onChanged: (v) =>
                    setState(() => _sessionReminders = v),
              ),
              Divider(
                  height: 1, color: AppColors.borderOf(context)),
              _SwitchTile(
                leading: const Icon(Icons.flag_rounded,
                    color: AppColors.hydrated, size: 22),
                label: 'daily_goal_alerts'.tr(),
                subtitle: 'daily_goal_alerts_sub'.tr(),
                value: _dailyGoalAlerts,
                activeColor: AppColors.hydrated,
                onChanged: (v) =>
                    setState(() => _dailyGoalAlerts = v),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── 3. HELP & TIPS ──────────────────────────────────────────────
          _Section(
            title: 'help_and_tips'.tr(),
            icon: Icons.help_outline_rounded,
            children: [
              _HelpTile(
                icon: Icons.play_circle_outline_rounded,
                color: primary,
                title: 'how_to_use_app'.tr(),
                steps: [
                  'how_to_use_step1'.tr(),
                  'how_to_use_step2'.tr(),
                  'how_to_use_step3'.tr(),
                  'how_to_use_step4'.tr(),
                  'how_to_use_step5'.tr(),
                ],
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              _HelpTile(
                icon: Icons.bluetooth_rounded,
                color: const Color(0xFF6C63FF),
                title: 'connecting_bracelet'.tr(),
                steps: [
                  'connecting_step1'.tr(),
                  'connecting_step2'.tr(),
                  'connecting_step3'.tr(),
                  'connecting_step4'.tr(),
                  'connecting_step5'.tr(),
                ],
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              _HelpTile(
                icon: Icons.psychology_rounded,
                color: const Color(0xFF9C27B0),
                title: 'how_ai_works'.tr(),
                steps: [
                  'ai_step1'.tr(),
                  'ai_step2'.tr(),
                  'ai_step3'.tr(),
                  'ai_step4'.tr(),
                  'ai_step5'.tr(),
                ],
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              _HelpTile(
                icon: Icons.calculate_rounded,
                color: AppColors.hydrated,
                title: 'how_goal_calculated'.tr(),
                steps: [
                  'goal_step1'.tr(),
                  'goal_step2'.tr(),
                  'goal_step3'.tr(),
                  'goal_step4'.tr(),
                  'goal_step5'.tr(),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── 4. ACCOUNT ──────────────────────────────────────────────────
          _Section(
            title: 'account'.tr(),
            icon: Icons.person_outline_rounded,
            children: [
              _InfoRow(
                icon: Icons.person_rounded,
                label: 'edit_profile'.tr(),
                value: auth.profile?.username ?? '—',
              ),
              Divider(height: 1, color: AppColors.borderOf(context)),
              _InfoRow(
                icon: Icons.email_outlined,
                label: 'email'.tr(),
                value: auth.profile?.email ?? '—',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── 5. SIGN OUT ─────────────────────────────────────────────────
          _SignOutButton(onTap: _logout),

          const SizedBox(height: 32),

          // ── VERSION (bottom right) ──────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${'app_title'.tr()} v1.0.0',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textMutedOf(context)
                      .withValues(alpha: 0.6),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// NOTIFICATION INFO BANNER
// ═══════════════════════════════════════════════════════════════════════════

class _NotificationInfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryOf(context).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryOf(context).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.primaryOf(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'notif_warning'.tr(),
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textMutedOf(context),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// HELP TILE
// ═══════════════════════════════════════════════════════════════════════════

class _HelpTile extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String title;
  final List<String> steps;

  const _HelpTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.steps,
  });

  @override
  State<_HelpTile> createState() => _HelpTileState();
}

class _HelpTileState extends State<_HelpTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(widget.icon,
                      size: 18, color: widget.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: AppColors.textMutedOf(context),
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.color.withValues(alpha: 0.15),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: widget.steps.map((step) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    step,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMutedOf(context),
                      height: 1.5,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SIGN OUT BUTTON
// ═══════════════════════════════════════════════════════════════════════════

class _SignOutButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SignOutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.dehydrated.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.dehydrated.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.logout_rounded,
              color: AppColors.dehydrated,
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              'sign_out'.tr(),
              style: const TextStyle(
                color: AppColors.dehydrated,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SECTION
// ═══════════════════════════════════════════════════════════════════════════

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: AppColors.borderOf(context), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon,
                    size: 16,
                    color: AppColors.primaryOf(context)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.textMutedOf(context),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.borderOf(context)),
          ...children,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SWITCH TILE
// ═══════════════════════════════════════════════════════════════════════════

class _SwitchTile extends StatelessWidget {
  final Widget? leading;
  final String label;
  final String subtitle;
  final bool value;
  final Color activeColor;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    this.leading,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.textPrimaryOf(context),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textMutedOf(context),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: activeColor,
            activeThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// INFO ROW
// ═══════════════════════════════════════════════════════════════════════════

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon,
            size: 18,
            color: AppColors.primaryOf(context)),
          const SizedBox(width: 12),
          Text(label,
            style: TextStyle(
              color: AppColors.textMutedOf(context),
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Text(value,
            style: TextStyle(
              color: AppColors.textPrimaryOf(context),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LANGUAGE TILE
// ═══════════════════════════════════════════════════════════════════════════

class _LanguageTile extends StatelessWidget {
  final String currentLang;
  final ValueChanged<String?> onChanged;

  const _LanguageTile({
    required this.currentLang,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.language_rounded,
              color: AppColors.primaryOf(context), size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('language'.tr(),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                Text('select_preferred_language'.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: currentLang,
                isDense: true,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryOf(context),
                ),
                dropdownColor: AppColors.surfaceOf(context),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'fr', child: Text('Français')),
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}