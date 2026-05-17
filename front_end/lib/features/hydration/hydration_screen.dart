import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/hydration_provider.dart';
import '../../core/providers/ble_provider.dart';
import '../../models/hydration_models.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/result_card.dart';
import '../../core/utils/advice_translator.dart';
import 'package:easy_localization/easy_localization.dart';

class HydrationScreen extends StatefulWidget {
  final double pendingWaterMl;
  const HydrationScreen({
    super.key,
    this.pendingWaterMl = 0,
  });

  @override
  State<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends State<HydrationScreen>
    with SingleTickerProviderStateMixin {
  final _capCtrl      = TextEditingController(text: '45.0');
  final _skinTempCtrl = TextEditingController(text: '32.5');
  final _condCtrl     = TextEditingController(text: '0.8');
  final _humCtrl      = TextEditingController(text: '55.0');
  final _ambTempCtrl  = TextEditingController(text: '25.0');

  AnalysisResult? _result;
  late AnimationController _resultCtrl;
  late Animation<double> _resultAnim;
  final _scrollController = ScrollController();

  // ✅ طريقة الإدخال المختارة
  String _method = ''; // 'ble' | 'manual' | 'later'

  @override
  void initState() {
    super.initState();
    _resultCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _resultAnim = CurvedAnimation(
      parent: _resultCtrl,
      curve: Curves.easeOutCubic,
    );
    // ✅ عند فتح الشاشة — أظهر Method Sheet أولاً
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkWaterBeforeStart());
  }

  @override
  void dispose() {
    _capCtrl.dispose();
    _skinTempCtrl.dispose();
    _condCtrl.dispose();
    _humCtrl.dispose();
    _ambTempCtrl.dispose();
    _resultCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToResults() {
    Future.delayed(const Duration(milliseconds: 450), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
        );
      }
    });
  }


  // ── Water Warning Dialog ────────────────────────────────────────────────
  Future<void> _checkWaterBeforeStart() async {
    final hydration = context.read<HydrationProvider>();
    final hasNoWater = hydration.waterConsumedToday == 0 &&
        widget.pendingWaterMl == 0;

    if (!hasNoWater) {
      _startFlow();
      return;
    }

    final lang = Localizations.localeOf(context).languageCode;

    final String title;
    final String message;
    final String btnLog;
    final String btnContinue;

    if (lang == 'ar') {
      title      = 'لم تسجّل ماء';
      message    = 'لم تسجّل أي ماء اليوم. هل تريد المتابعة على أي حال؟';
      btnLog     = 'سجّل الماء';
      btnContinue = 'متابعة';
    } else if (lang == 'fr') {
      title      = 'Aucune eau enregistrée';
      message    = "Vous n'avez pas enregistré d'eau aujourd'hui. Continuer quand même ?";
      btnLog     = 'Enregistrer';
      btnContinue = 'Continuer';
    } else {
      title      = 'No Water Logged';
      message    = "You haven't logged any water today. Continue anyway?";
      btnLog     = 'Log Water';
      btnContinue = 'Continue';
    }

    if (!mounted) return;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.water_drop_outlined, color: AppColors.warning),
            const SizedBox(width: 10),
            Flexible(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'log'),
            child: Text(btnLog,
              style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.hydrated,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, 'continue'),
            child: Text(btnContinue),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (result == 'log') {
      // Go back to home so user can log water
      Navigator.pop(context);
    } else {
      // Proceed with the normal flow
      _startFlow();
    }
  }

  Future<void> _startFlow() async {
    final ble = context.read<BleProvider>();

    // 1. Show Activity Sheet FIRST
    final sessionStarted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ActivityBottomSheet(
        pendingWaterMl: widget.pendingWaterMl,
      ),
    );

    // If user closed the sheet without starting a session, stop here.
    if (sessionStarted != true || !mounted) return;

    // 2. Check if bracelet is already connected
    if (ble.isConnected) {
      setState(() => _method = 'ble');
      if (ble.latestData != null) {
        await _runAnalysisWithBLE(ble.latestData!);
      }
      return;
    }

    // 3. If not connected, show Method Sheet (With Bracelet / Do it Later)
    final method = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MethodSheet(bleConnected: ble.isConnected),
    );

    if (method == null || !mounted) return;
    setState(() => _method = method);

    // 4. Do it Later
    if (method == 'later') {
      // Session already started by Activity sheet, just go home
      if (mounted) Navigator.pop(context);
      return;
    }
  }

  // ✅ تشغيل AI بقيم السوار
  Future<void> _runAnalysisWithBLE(dynamic bleData) async {
    final hydration = context.read<HydrationProvider>();
    final result = await hydration.analyzeFinal(
      electricalCapacitance: bleData.capacitance,
      skinTemperature:       bleData.skinTemp,
      skinConductance:       bleData.conductance,
      ambientHumidity:       bleData.humidity,
      ambientTemperature:    bleData.ambientTemp,
    );
    if (result != null && mounted) {
      setState(() => _result = result);
      _resultCtrl..reset()..forward();
      _scrollToResults();
    }
    final ble = context.read<BleProvider>();
    if (result?.vibrate == true && ble.isConnected) {
      await ble.sendLedOn();
    }
  }

  // ✅ تشغيل AI بقيم يدوية
  Future<void> _runAnalysisManual() async {
    final hydration = context.read<HydrationProvider>();
    final result = await hydration.analyzeFinal(
      electricalCapacitance: double.tryParse(_capCtrl.text)      ?? 45,
      skinTemperature:       double.tryParse(_skinTempCtrl.text) ?? 32.5,
      skinConductance:       double.tryParse(_condCtrl.text)     ?? 0.8,
      ambientHumidity:       double.tryParse(_humCtrl.text)      ?? 55,
      ambientTemperature:    double.tryParse(_ambTempCtrl.text)  ?? 25,
    );
    if (result != null && mounted) {
      setState(() => _result = result);
      _resultCtrl..reset()..forward();
      _scrollToResults();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final hydration = context.watch<HydrationProvider>();
    final ble       = context.watch<BleProvider>();
    final profile   = auth.profile;

    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AppColors.backgroundOf(context),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded,
            color: AppColors.textPrimaryOf(context), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const SizedBox.shrink(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(
              horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── HEADER ──────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('ai_analysis'.tr(),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(context),
                      letterSpacing: -0.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: ble.isConnected
                          ? AppColors.hydrated.withValues(alpha: 0.10)
                          : AppColors.warning.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ble.isConnected
                            ? AppColors.hydrated
                            : AppColors.warning,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ble.isConnected
                              ? Icons.bluetooth_connected_rounded
                              : Icons.bluetooth_disabled_rounded,
                          size: 12,
                          color: ble.isConnected
                              ? AppColors.hydrated
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          ble.isConnected
                              ? 'bracelet_on'.tr()
                              : 'no_bracelet'.tr(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ble.isConnected
                                ? AppColors.hydrated
                                : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── YOUR INFO ────────────────────────────────────────────────
              _SectionCard(
                title: 'your_info'.tr(),
                icon: Icons.person_rounded,
                child: profile == null
                    ? Center(
                        child: Text('loading_profile'.tr(),
                          style: TextStyle(color: Colors.grey)))
                    : Row(
                        children: [
                          _InfoChip(icon: Icons.person_rounded,
                            label: 'gender'.tr(),
                            value: profile.gender ?? '—'),
                          const SizedBox(width: 10),
                          _InfoChip(icon: Icons.monitor_weight_rounded,
                            label: 'weight'.tr(),
                            value: profile.weight != null
                                ? '${profile.weight!.toStringAsFixed(0)} kg'
                                : '—'),
                          const SizedBox(width: 10),
                          _InfoChip(icon: Icons.cake_rounded,
                            label: 'age'.tr(),
                            value: profile.age != null
                                ? '${profile.age} ${'years_short'.tr()}'
                                : '—'),
                        ],
                      ),
              ),

              const SizedBox(height: 14),

              // ── SESSION INFO ─────────────────────────────────────────────
              if (hydration.currentSession != null) ...[
                _SectionCard(
                  title: 'session_info'.tr(),
                  icon: Icons.tune_rounded,
                  child: Column(
                    children: [
                      _SessionInfoTile(
                        icon: Icons.directions_run_rounded,
                        label: 'activity'.tr(),
                        value: hydration.currentSession!.activityLevel.tr(),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOf(context)
                              .withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.primaryOf(context)
                                .withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.water_drop_rounded,
                              color: AppColors.primaryOf(context),
                              size: 20),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text('water_consumed_today'.tr(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMutedOf(
                                        context))),
                                const SizedBox(height: 2),
                                Text(
                                  '${hydration.waterConsumedToday.toStringAsFixed(0)} ${'ml'.tr()}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryOf(
                                        context))),
                              ],
                            ),
                            const Spacer(),
                            Icon(Icons.lock_rounded,
                              size: 14,
                              color: AppColors.textMutedOf(context)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],



              // ── RUN BUTTON ───────────────────────────────────────────────
              if (hydration.currentSession != null)
                AppButton(
                  label: 'start_run_analysis'.tr(),
                  icon: Icons.auto_awesome_rounded,
                  isLoading: hydration.isLoading,
                  onPressed: _startFlow,
                )
              else if (_result == null)
                // ── No session yet — show Start button ───────────────────
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.primaryOf(context)
                                .withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            size: 48,
                            color: AppColors.primaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'no_analysis_yet'.tr(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'run_ai_to_see'.tr(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: AppButton(
                            label: 'start_run_analysis'.tr(),
                            icon: Icons.play_arrow_rounded,
                            isLoading: false,
                            onPressed: _checkWaterBeforeStart,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // ── RESULT ───────────────────────────────────────────────────
              if (_result != null) ...[
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _resultAnim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.1),
                      end: Offset.zero,
                    ).animate(_resultAnim),
                    child: ResultCard(result: _result!),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.pushNamedAndRemoveUntil(
                      context, '/home', (route) => false,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOf(context),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.home_rounded, size: 20),
                    label: Text('save_and_go_home'.tr(),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// METHOD SHEET ✅ جديد — الخطوة الأولى
// ═══════════════════════════════════════════════════════════════════════════

class _MethodSheet extends StatelessWidget {
  final bool bleConnected;
  const _MethodSheet({required this.bleConnected});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24, 16, 24,
        (MediaQuery.of(context).viewInsets.bottom + 24).clamp(24.0, double.infinity),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('choose_method'.tr(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text('choose_method_sub'.tr(),
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 24),

          // BLE
          _OptionTile(
            icon: Icons.bluetooth_rounded,
            iconColor: AppColors.hydrated,
            title: 'with_bracelet'.tr(),
            subtitle: bleConnected
                ? 'bracelet_connected_sub'.tr()
                : 'connect_bracelet_first'.tr(),
            trailing: bleConnected
                ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color:
                          AppColors.hydrated.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('ready'.tr(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.hydrated,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : null,
            onTap: () {
              if (bleConnected) {
                Navigator.pop(context, 'ble');
              } else {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/bracelet');
              }
            },
          ),
          const SizedBox(height: 12),

          // Do it Later
          _OptionTile(
            icon: Icons.access_time_rounded,
            iconColor: AppColors.textMutedOf(context),
            title: 'do_it_later'.tr(),
            subtitle: 'start_without_skin'.tr(),
            onTap: () => Navigator.pop(context, 'later'),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// OPTION TILE
// ═══════════════════════════════════════════════════════════════════════════

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _OptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppColors.borderOf(context), width: 0.8),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMutedOf(context),
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ] else
              Icon(Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textMutedOf(context)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ACTIVITY BOTTOM SHEET
// ═══════════════════════════════════════════════════════════════════════════

class _ActivityBottomSheet extends StatefulWidget {
  final double pendingWaterMl;
  const _ActivityBottomSheet({this.pendingWaterMl = 0});

  @override
  State<_ActivityBottomSheet> createState() =>
      _ActivityBottomSheetState();
}

class _ActivityBottomSheetState extends State<_ActivityBottomSheet> {
  String _selected = 'Moderate';
  bool _loading = false;

  final _activities = [
    {
      'label': 'ActivityLow',
      'icon': Icons.self_improvement_rounded,
      'desc': 'Desk work, rest'
    },
    {
      'label': 'ActivityModerate',
      'icon': Icons.directions_walk_rounded,
      'desc': 'Walking, light exercise'
    },
    {
      'label': 'ActivityHigh',
      'icon': Icons.fitness_center_rounded,
      'desc': 'Running, intense workout'
    },
  ];

  Future<void> _start() async {
    setState(() => _loading = true);
    final hydration = context.read<HydrationProvider>();
    final ble = context.read<BleProvider>();

    // ✅ إذا session موجودة → لا تبدأ جديدة
    if (hydration.currentSession != null) {
      setState(() => _loading = false);
      if (mounted) Navigator.pop(context, true);
      return;
    }

    double? ambientTemp;
    double? ambientHum;
    if (ble.isConnected && ble.latestData != null) {
      ambientTemp = ble.latestData!.ambientTemp;
      ambientHum  = ble.latestData!.humidity;
    }

    final ok = await hydration.startSession(
      activityLevel: _selected,
      ambientTemperature: ambientTemp,
      ambientHumidity: ambientHum,
      pendingWaterMl: widget.pendingWaterMl,
    );

    setState(() => _loading = false);
    if (mounted) Navigator.pop(context, ok);
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.backgroundOf(context),
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24, 16, 24,
        (MediaQuery.of(context).viewInsets.bottom + 24).clamp(24.0, double.infinity),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderOf(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('choose_activity'.tr(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'choose_activity_sub'.tr(),
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 24),

          ..._activities.map((a) {
            final label = a['label'] as String;
            final icon  = a['icon'] as IconData;
            final desc  = a['desc'] as String;
            final sel   = label == _selected;

            return GestureDetector(
              onTap: () {
                if (_loading) return;
                setState(() => _selected = label);
                _start();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: sel
                      ? primary.withValues(alpha: 0.10)
                      : AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: sel
                        ? primary
                        : AppColors.borderOf(context),
                    width: sel ? 1.5 : 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: sel
                            ? primary.withValues(alpha: 0.15)
                            : AppColors.borderOf(context)
                                .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 22,
                        color: sel
                            ? primary
                            : AppColors.textMutedOf(context)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label.tr(),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: sel
                                  ? primary
                                  : AppColors.textPrimaryOf(
                                      context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text('${label}_desc'.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  AppColors.textMutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sel)
                      _loading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: primary,
                              ))
                          : Icon(Icons.check_circle_rounded,
                              color: primary, size: 22),
                  ],
                ),
              ),
            );
          }),

          if (widget.pendingWaterMl > 0) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.hydrated.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.hydrated.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.water_drop_rounded,
                    size: 16, color: AppColors.hydrated),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.pendingWaterMl.toInt()} ${'ml_logged_auto'.tr()}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.hydrated,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SESSION INFO TILE
// ═══════════════════════════════════════════════════════════════════════════

class _SessionInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SessionInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryOf(context).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              AppColors.primaryOf(context).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryOf(context)),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMutedOf(context))),
              Text(value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context))),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// INFO CHIP
// ═══════════════════════════════════════════════════════════════════════════

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color:
              AppColors.primaryOf(context).withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.primaryOf(context)
                .withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 18, color: AppColors.primaryOf(context)),
            const SizedBox(height: 4),
            Text(value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryOf(context))),
            Text(label,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textMutedOf(context))),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SECTION CARD
// ═══════════════════════════════════════════════════════════════════════════

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: AppColors.borderOf(context), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryOf(context)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon,
                    size: 16,
                    color: AppColors.primaryOf(context)),
              ),
              const SizedBox(width: 10),
              Text(title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.textPrimaryOf(context),
                  letterSpacing: -0.1,
                ),
              ),
              if (trailing != null) ...[
                const Spacer(),
                trailing!
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SENSOR FIELD
// ═══════════════════════════════════════════════════════════════════════════

class _SensorField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;

  const _SensorField({required this.ctrl, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(
          color: AppColors.textPrimaryOf(context), fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
            color: AppColors.textMutedOf(context), fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: AppColors.borderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: AppColors.primaryOf(context), width: 1.5),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LIVE SENSOR DISPLAY
// ═══════════════════════════════════════════════════════════════════════════

class _LiveSensorDisplay extends StatelessWidget {
  final dynamic data;
  const _LiveSensorDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _SensorTile('Capacitance',
            '${data.capacitance.toStringAsFixed(1)} pF'),
        _SensorTile(
            'Skin Temp', '${data.skinTemp.toStringAsFixed(1)} °C'),
        _SensorTile('Conductance',
            '${data.conductance.toStringAsFixed(2)} µS'),
        _SensorTile(
            'Humidity', '${data.humidity.toStringAsFixed(0)} %'),
        _SensorTile('Ambient',
            '${data.ambientTemp.toStringAsFixed(1)} °C'),
      ],
    );
  }
}

class _SensorTile extends StatelessWidget {
  final String label;
  final String value;
  const _SensorTile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color:
            AppColors.primaryOf(context).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryOf(context)
              .withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
            style: TextStyle(
              fontSize: 10,
              color: AppColors.textMutedOf(context))),
          const SizedBox(height: 2),
          Text(value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryOf(context))),
        ],
      ),
    );
  }
}
