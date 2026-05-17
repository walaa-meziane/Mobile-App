import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../widgets/custom_button.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primaryOf(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF0D1B2A), Color(0xFF0A3056)]
                : const [Color(0xFFE8F7FE), Color(0xFFFFFFFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
                horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const _LanguageSelector(),
                const SizedBox(height: 12),

                // Logo
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark ? null : Colors.white,
                    gradient: isDark
                        ? const LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.secondary
                            ],
                          )
                        : null,
                    border: isDark
                        ? null
                        : Border.all(
                            color: AppColors.lightPrimary
                                .withValues(alpha: 0.3),
                            width: 2,
                          ),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.35),
                        blurRadius: 24,
                        spreadRadius: 4,
                      )
                    ],
                  ),
                  child: Icon(
                    Icons.water_drop_rounded,
                    size: 44,
                    color: isDark ? Colors.white : primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'app_title'.tr(),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'app_subtitle'.tr(),
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
                const SizedBox(height: 36),

                // Tab bar
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: TabBar(
                    controller: _tabCtrl,
                    indicator: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor:
                        AppColors.textMutedOf(context),
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w600),
                    tabs: [
                      Tab(text: 'login_tab'.tr()),
                      Tab(text: 'signup_tab'.tr()),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  height: 620, // ✅ زيادة للـ height field
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: const [
                      _LoginForm(),
                      _RegisterForm(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LOGIN FORM
// ═══════════════════════════════════════════════════════════════════════════

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok =
        await auth.login(_userCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(auth.error ?? 'login_failed'.tr()),
        backgroundColor: AppColors.dehydrated,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textMuted = AppColors.textMutedOf(context);

    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _userCtrl,
            style:
                TextStyle(color: AppColors.textPrimaryOf(context)),
            decoration: InputDecoration(
              hintText: 'username'.tr(),
              prefixIcon: Icon(Icons.person_outline_rounded,
                  color: textMuted),
            ),
            validator: (v) => v == null || v.isEmpty
                ? 'username_error'.tr()
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passCtrl,
            obscureText: _obscure,
            style:
                TextStyle(color: AppColors.textPrimaryOf(context)),
            decoration: InputDecoration(
              hintText: 'password'.tr(),
              prefixIcon:
                  Icon(Icons.lock_outline_rounded, color: textMuted),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: textMuted,
                ),
                onPressed: () =>
                    setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => v == null || v.isEmpty
                ? 'password_error'.tr()
                : null,
          ),
          const SizedBox(height: 32),
          AppButton(
            label: 'btn_login'.tr(),
            icon: Icons.login_rounded,
            isLoading: auth.isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// REGISTER FORM
// ═══════════════════════════════════════════════════════════════════════════

class _RegisterForm extends StatefulWidget {
  const _RegisterForm();

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  int _currentStep = 0;
  bool _isChecking = false; // loading while server validates email

  // Step 1
  final _step1Key = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  // Step 2
  final _step2Key = GlobalKey<FormState>();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController(); // ✅ جديد
  DateTime? _dateOfBirth;
  String? _gender;

  @override
  void dispose() {
    _userCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose(); // ✅ جديد
    super.dispose();
  }

  Future<void> _nextStep() async {
    if (!_step1Key.currentState!.validate()) return;

    setState(() => _isChecking = true);
    final errors = await ApiService.checkEmail(
      email: _emailCtrl.text.trim(),
      username: _userCtrl.text.trim(),
    );
    setState(() => _isChecking = false);

    if (!mounted) return;

    if (errors != null) {
      // Show field-specific snackbar
      final lang = Localizations.localeOf(context).languageCode;
      String msg;
      if (errors.containsKey('email') && errors.containsKey('username')) {
        msg = lang == 'ar'
            ? 'البريد الإلكتروني واسم المستخدم مستخدمان بالفعل'
            : lang == 'fr'
                ? 'Email et nom d\'utilisateur déjà utilisés'
                : 'Email and username are already taken';
      } else if (errors.containsKey('email')) {
        msg = lang == 'ar'
            ? 'هذا البريد الإلكتروني مستخدم بالفعل'
            : lang == 'fr'
                ? 'Cet email est déjà utilisé'
                : 'This email is already taken';
      } else {
        msg = lang == 'ar'
            ? 'اسم المستخدم مستخدم بالفعل'
            : lang == 'fr'
                ? 'Ce nom d\'utilisateur est déjà utilisé'
                : 'This username is already taken';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.dehydrated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    setState(() => _currentStep = 1);
  }

  void _previousStep() {
    setState(() => _currentStep = 0);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 5),
      helpText: 'Select your date of birth',
    );
    if (picked != null) {
      setState(() => _dateOfBirth = picked);
    }
  }

  Future<void> _submit() async {
    if (!_step2Key.currentState!.validate()) return;
    if (_dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select your date of birth'),
      ));
      return;
    }
    if (_gender == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select your gender'),
      ));
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      _userCtrl.text.trim(),
      _emailCtrl.text.trim(),
      _passCtrl.text,
      dateOfBirth: _dateOfBirth!,
      weight: double.parse(_weightCtrl.text),
      height: double.tryParse(_heightCtrl.text), // ✅ جديد
      gender: _gender!,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(auth.error ?? 'Registration failed'),
        backgroundColor: AppColors.dehydrated,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _StepIndicator(currentStep: _currentStep),
        const SizedBox(height: 20),
        Expanded(
          child:
              _currentStep == 0 ? _buildStep1() : _buildStep2(),
        ),
      ],
    );
  }

  Widget _buildStep1() {
    final textMuted = AppColors.textMutedOf(context);

    return Form(
      key: _step1Key,
      child: SingleChildScrollView(
        child: Column(
          children: [
            TextFormField(
              controller: _userCtrl,
              style: TextStyle(
                  color: AppColors.textPrimaryOf(context)),
              decoration: InputDecoration(
                hintText: 'username'.tr(),
                prefixIcon: Icon(Icons.person_outline_rounded,
                    color: textMuted),
              ),
              validator: (v) => v == null || v.length < 3
                  ? 'username_short'.tr()
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(
                  color: AppColors.textPrimaryOf(context)),
              decoration: InputDecoration(
                hintText: 'email'.tr(),
                prefixIcon:
                    Icon(Icons.email_outlined, color: textMuted),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'email_error'.tr();
                }
                // Full email regex: name@domain.ext
                final emailRegex = RegExp(
                  r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
                );
                if (!emailRegex.hasMatch(v.trim())) {
                  final lang = Localizations.localeOf(context).languageCode;
                  return lang == 'ar'
                      ? 'البريد الإلكتروني غير صحيح (مثال: name@gmail.com)'
                      : lang == 'fr'
                          ? 'Email invalide (ex: nom@gmail.com)'
                          : 'Invalid email (e.g. name@gmail.com)';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscure,
              style: TextStyle(
                  color: AppColors.textPrimaryOf(context)),
              decoration: InputDecoration(
                hintText: 'password_hint'.tr(),
                prefixIcon: Icon(Icons.lock_outline_rounded,
                    color: textMuted),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: textMuted,
                  ),
                  onPressed: () =>
                      setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => v == null || v.length < 8
                  ? 'password_short'.tr()
                  : null,
            ),
            const SizedBox(height: 28),
            AppButton(
              label: 'btn_next'.tr(),
              icon: Icons.arrow_forward_rounded,
              isLoading: _isChecking,
              onPressed: _isChecking ? null : _nextStep,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    final auth = context.watch<AuthProvider>();
    final textMuted = AppColors.textMutedOf(context);

    return Form(
      key: _step2Key,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Date of Birth ──
            Text('date_of_birth'.tr(),
              style: TextStyle(
                fontSize: 12,
                color: textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        color: textMuted, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      _dateOfBirth == null
                          ? 'select_date'.tr()
                          : '${_dateOfBirth!.year}/${_dateOfBirth!.month.toString().padLeft(2, '0')}/${_dateOfBirth!.day.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 15,
                        color: _dateOfBirth == null
                            ? textMuted
                            : AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ── Weight ──
            Text('weight_kg'.tr(),
              style: TextStyle(
                fontSize: 12,
                color: textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _weightCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(
                  color: AppColors.textPrimaryOf(context)),
              decoration: InputDecoration(
                hintText: 'weight_hint'.tr(),
                prefixIcon: Icon(
                    Icons.monitor_weight_outlined,
                    color: textMuted),
              ),
              validator: (v) {
                if (v == null || v.isEmpty)
                  return 'weight_error'.tr();
                final n = double.tryParse(v);
                if (n == null) return 'weight_invalid'.tr();
                if (n < 20 || n > 300)
                  return 'weight_range'.tr();
                return null;
              },
            ),
            const SizedBox(height: 14),

            // ── Height ✅ جديد ──
            Text('height_cm'.tr(),
              style: TextStyle(
                fontSize: 12,
                color: textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _heightCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(
                  color: AppColors.textPrimaryOf(context)),
              decoration: InputDecoration(
                hintText: 'height_hint'.tr(),
                prefixIcon:
                    Icon(Icons.height_rounded, color: textMuted),
              ),
              validator: (v) {
                if (v == null || v.isEmpty)
                  return 'height_error'.tr();
                final n = double.tryParse(v);
                if (n == null) return 'weight_invalid'.tr();
                if (n < 50 || n > 250)
                  return 'height_range'.tr();
                return null;
              },
            ),
            const SizedBox(height: 14),

            // ── Gender ──
            Text('gender'.tr(),
              style: TextStyle(
                fontSize: 12,
                color: textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _gender,
              style: TextStyle(
                  color: AppColors.textPrimaryOf(context)),
              dropdownColor: AppColors.surfaceOf(context),
              decoration: InputDecoration(
                hintText: 'select_gender'.tr(),
                prefixIcon:
                    Icon(Icons.wc_rounded, color: textMuted),
              ),
              selectedItemBuilder: (context) => [
                Text('gender_male'.tr(),
                    style: TextStyle(color: AppColors.textPrimaryOf(context))),
                Text('gender_female'.tr(),
                    style: TextStyle(color: AppColors.textPrimaryOf(context))),
              ],
              items: [
                DropdownMenuItem(
                    key: const ValueKey('Male'),
                    value: 'Male',
                    child: Text('gender_male'.tr())),
                DropdownMenuItem(
                    key: const ValueKey('Female'),
                    value: 'Female',
                    child: Text('gender_female'.tr())),
              ],
              onChanged: (v) => setState(() => _gender = v),
              validator: (v) =>
                  v == null ? 'gender_error'.tr() : null,
            ),

            const SizedBox(height: 28),

            // ── Back + Create Account ──
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: AppButton(
                    label: 'btn_back'.tr(),
                    icon: Icons.arrow_back_rounded,
                    isOutlined: true,
                    onPressed: _previousStep,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'btn_create_account'.tr(),
                    icon: Icons.check_rounded,
                    isLoading: auth.isLoading,
                    onPressed: _submit,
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

// ═══════════════════════════════════════════════════════════════════════════
// STEP INDICATOR
// ═══════════════════════════════════════════════════════════════════════════

class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOf(context);
    final border = AppColors.borderOf(context);
    final textMuted = AppColors.textMutedOf(context);
    final textPrimary = AppColors.textPrimaryOf(context);

    return Row(
      children: [
        _buildStepCircle(
          stepNumber: 1,
          label: 'step_account'.tr(),
          isActive: true,
          isCompleted: currentStep > 0,
          primary: primary,
          border: border,
          textMuted: textMuted,
          textPrimary: textPrimary,
        ),
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: currentStep > 0 ? primary : border,
          ),
        ),
        _buildStepCircle(
          stepNumber: 2,
          label: 'step_personal'.tr(),
          isActive: currentStep >= 1,
          isCompleted: false,
          primary: primary,
          border: border,
          textMuted: textMuted,
          textPrimary: textPrimary,
        ),
      ],
    );
  }

  Widget _buildStepCircle({
    required int stepNumber,
    required String label,
    required bool isActive,
    required bool isCompleted,
    required Color primary,
    required Color border,
    required Color textMuted,
    required Color textPrimary,
  }) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? primary : Colors.transparent,
            border: Border.all(
              color: isActive ? primary : border,
              width: 2,
            ),
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 18)
                : Text(
                    '$stepNumber',
                    style: TextStyle(
                      color:
                          isActive ? Colors.white : textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isActive
                ? FontWeight.w600
                : FontWeight.normal,
            color: isActive ? textPrimary : textMuted,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LANGUAGE SELECTOR
// ═══════════════════════════════════════════════════════════════════════════

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    final currentLang = context.locale.languageCode;

    return Align(
      alignment: Alignment.topRight,
      child: Container(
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
            icon: Icon(Icons.language_rounded, size: 18, color: AppColors.primaryOf(context)),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
            dropdownColor: AppColors.surfaceOf(context),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('EN  ')),
              DropdownMenuItem(value: 'fr', child: Text('FR  ')),
              DropdownMenuItem(value: 'ar', child: Text('AR  ')),
            ],
            onChanged: (val) {
              if (val != null) {
                context.setLocale(Locale(val));
              }
            },
          ),
        ),
      ),
    );
  }
}