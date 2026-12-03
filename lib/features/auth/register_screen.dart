import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';

import '../../core/errors/error_handler.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/validation/input_validators.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/watchlist_provider.dart';
import '../../repositories/auth_repository.dart';
import '../../services/watchlist_service.dart';

class RegisterScreen extends StatefulWidget {
  RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  AuthRepository get _authRepository => AuthRepository.instance;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> register() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirm = confirmPasswordController.text;

    if (!InputValidators.isEmail(email)) {
      _showSnack('register.invalidEmail'.tr());
      return;
    }

    if (!InputValidators.isPassword(password)) {
      _showSnack('register.passwordTooShort'.tr());
      return;
    }

    if (password != confirm) {
      _showSnack('register.passwordMismatch'.tr());
      return;
    }

    setState(() => isLoading = true);

    try {
      await _authRepository.register(email: email, password: password);

      if (!mounted) return;

      // Grab the global WatchlistProvider reference before navigation
      // removes this widget from the tree.
      final watchlistProvider = Provider.of<WatchlistProvider>(
        context,
        listen: false,
      );

      // Fire guest watchlist migration asynchronously — never blocks auth flow.
      // Refreshes the in-memory cache once migration completes.
      WatchlistService.instance
          .migrateLocalToFirestore()
          .then((_) {
            watchlistProvider.refresh();
          })
          .catchError((_) {});

      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        'register.registerFailed'.tr(
          namedArgs: {'error': ErrorHandler.message(e)},
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = _RegisterUi.of(context);

    return Scaffold(
      backgroundColor: ui.background,
      body: Container(
        decoration: BoxDecoration(gradient: ui.gradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 18, 24, 28),
            children: [
              _TopBar(
                title: 'register.title'.tr(),
                subtitle: 'register.subtitle'.tr(),
                ui: ui,
              ),

              SizedBox(height: 38),

              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'O',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 36),

              _Input(
                controller: emailController,
                hint: 'register.emailHint'.tr(),
                icon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
                ui: ui,
              ),

              SizedBox(height: 16),

              _Input(
                controller: passwordController,
                hint: 'register.passwordHint'.tr(),
                icon: Icons.lock_rounded,
                obscureText: obscurePassword,
                ui: ui,
                suffix: IconButton(
                  onPressed: () {
                    setState(() {
                      obscurePassword = !obscurePassword;
                    });
                  },
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: ui.muted,
                  ),
                ),
              ),

              SizedBox(height: 16),

              _Input(
                controller: confirmPasswordController,
                hint: 'register.confirmPasswordHint'.tr(),
                icon: Icons.verified_user_rounded,
                obscureText: obscurePassword,
                ui: ui,
              ),

              SizedBox(height: 28),

              SizedBox(
                height: 48,
                child: Container(
                  decoration: BoxDecoration(
                    color: isLoading
                        ? AppColors.brand.withValues(alpha: 0.4)
                        : AppColors.brand,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isLoading ? null : register,
                    icon: Icon(Icons.person_add_rounded),
                    label: Text(
                      isLoading
                          ? 'register.creating'.tr()
                          : 'register.createButton'.tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'register.haveAccount'.tr(),
                    style: TextStyle(color: ui.muted),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, AppRoutes.login);
                    },
                    child: Text(
                      'register.signIn'.tr(),
                      style: const TextStyle(
                        color: AppColors.brand,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisterUi {
  final bool isDark;
  final Color background;
  final Color card;
  final Color text;
  final Color muted;
  final Color border;
  final LinearGradient gradient;

  _RegisterUi({
    required this.isDark,
    required this.background,
    required this.card,
    required this.text,
    required this.muted,
    required this.border,
    required this.gradient,
  });

  factory _RegisterUi.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _RegisterUi(
      isDark: isDark,
      background: AppThemeColors.background(context),
      card: AppThemeColors.surface(context),
      text: AppThemeColors.text(context),
      muted: AppThemeColors.muted(context),
      border: AppThemeColors.border(context),
      gradient: AppThemeColors.pageGradient(context),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final _RegisterUi ui;

  _TopBar({required this.title, required this.subtitle, required this.ui});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (Navigator.canPop(context))
          Container(
            width: 44,
            height: 44,
            margin: const EdgeInsetsDirectional.only(end: 10),
            decoration: BoxDecoration(
              color: ui.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ui.border),
            ),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(Icons.arrow_back_rounded, color: ui.text, size: 20),
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: ui.text,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: ui.muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Input extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final _RegisterUi ui;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;

  _Input({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.ui,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: TextStyle(color: ui.text, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: ui.muted),
        prefixIcon: Icon(icon, color: AppColors.primary),
        suffixIcon: suffix,
        filled: true,
        fillColor: ui.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ui.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
