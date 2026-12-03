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

class LoginScreen extends StatefulWidget {
  LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  AuthRepository get _authRepository => AuthRepository.instance;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (!InputValidators.isEmail(email)) {
      _showSnack('register.invalidEmail'.tr());
      return;
    }

    if (!InputValidators.isPassword(password)) {
      _showSnack('register.passwordTooShort'.tr());
      return;
    }

    setState(() => isLoading = true);

    try {
      await _authRepository.login(email: email, password: password);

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
      _showSnack(ErrorHandler.message(e));
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = _AuthFormUi.of(context);

    return Scaffold(
      backgroundColor: ui.background,
      body: Container(
        decoration: BoxDecoration(gradient: ui.gradient),
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(24, 18, 24, 28),
            children: [
              _TopBar(
                title: 'auth.welcomeBack'.tr(),
                subtitle: 'auth.loginSubtitle'.tr(),
                ui: ui,
              ),

              SizedBox(height: 38),

              _LogoBox(ui: ui),

              SizedBox(height: 36),

              _Input(
                controller: emailController,
                hint: 'auth.email'.tr(),
                icon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
                ui: ui,
              ),

              SizedBox(height: 16),

              _Input(
                controller: passwordController,
                hint: 'auth.password'.tr(),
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

              SizedBox(height: 28),

              _GradientSubmitButton(
                text: isLoading ? 'auth.signingIn'.tr() : 'auth.signIn'.tr(),
                icon: Icons.login_rounded,
                onTap: isLoading ? null : login,
              ),

              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.passwordReset,
                  ),
                  child: Text('launch.forgotPassword'.tr()),
                ),
              ),

              SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'auth.noAccount'.tr(),
                    style: TextStyle(color: ui.muted),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.register,
                      );
                    },
                    child: Text(
                      'auth.createOne'.tr(),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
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

class _AuthFormUi {
  final bool isDark;
  final Color background;
  final Color card;
  final Color text;
  final Color muted;
  final Color border;
  final LinearGradient gradient;

  _AuthFormUi({
    required this.isDark,
    required this.background,
    required this.card,
    required this.text,
    required this.muted,
    required this.border,
    required this.gradient,
  });

  factory _AuthFormUi.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _AuthFormUi(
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
  final _AuthFormUi ui;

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
              icon: Icon(
                Icons.arrow_back_rounded,
                color: ui.text,
                size: 20,
              ),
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

class _LogoBox extends StatelessWidget {
  final _AuthFormUi ui;

  _LogoBox({required this.ui});

  @override
  Widget build(BuildContext context) {
    return Center(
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
    );
  }
}

class _Input extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final _AuthFormUi ui;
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
          borderSide: BorderSide(color: ui.border),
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

class _GradientSubmitButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onTap;

  _GradientSubmitButton({
    required this.text,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Container(
        decoration: BoxDecoration(
          color: onTap == null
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
          onPressed: onTap,
          icon: Icon(icon),
          label: Text(
            text,
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
        ),
      ),
    );
  }
}
