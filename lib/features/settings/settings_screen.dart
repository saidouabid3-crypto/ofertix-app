import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../core/config/environment.dart';
import '../../core/config/store_flags.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_languages.dart';
import '../../core/constants/app_countries.dart';
import '../../providers/theme_provider.dart';

import '../cashback/cashback_screen.dart';
import '../admin/admin_command_center_screen.dart';
import '../../services/profile_service.dart';
import 'blocked_users_screen.dart';
import 'settings_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SettingsProvider()..initialize(),
      child: Consumer<SettingsProvider>(
        builder: (context, provider, child) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final background = AppThemeColors.background(context);
          final text = AppThemeColors.text(context);
          if (provider.isLoading) {
            return Scaffold(
              backgroundColor: background,
              body: const Center(
                child: CircularProgressIndicator(color: AppColors.orange),
              ),
            );
          }

          return Scaffold(
            backgroundColor: background,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: text,
              title: const Text('Settings'),
            ),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _HeaderCard(
                  title: 'Ofertix Settings',
                  subtitle: 'Control your shopping experience',
                  icon: Icons.settings_rounded,
                ),

                const SizedBox(height: 28),

                const _SectionTitle('Language'),

                ...AppLanguages.supported.map((lang) {
                  final selected = provider.language == lang['code'];

                  return _OptionTile(
                    title: lang['name']!,
                    subtitle: lang['code']!.toUpperCase(),
                    selected: selected,
                    icon: Icons.language_rounded,
                    onTap: () async {
                      await provider.changeLanguage(lang['code']!);

                      if (!context.mounted) return;

                      await context.setLocale(Locale(lang['code']!));
                    },
                  );
                }),

                const SizedBox(height: 28),

                const _SectionTitle('Country'),

                ...AppCountries.supported.map((country) {
                  final selected = provider.country == country['code'];

                  return _OptionTile(
                    title: country['name']!,
                    subtitle: '${country['code']} • ${country['currency']}',
                    selected: selected,
                    icon: Icons.public_rounded,
                    onTap: () {
                      provider.changeCountry(
                        countryCode: country['code']!,
                        currencyCode: country['currency']!,
                      );
                    },
                  );
                }),

                const SizedBox(height: 28),

                const _SectionTitle('Preferences'),

                _SwitchTile(
                  title: 'Dark Mode',
                  subtitle: 'Use premium dark theme',
                  value: isDark,
                  icon: Icons.dark_mode_rounded,
                  onChanged: (value) async {
                    await context.read<ThemeProvider>().toggleTheme(value);
                    await provider.changeTheme(value);
                  },
                ),

                _SwitchTile(
                  title: 'Notifications',
                  subtitle: 'Deals, price drops and AI alerts',
                  value: provider.notificationsEnabled,
                  icon: Icons.notifications_active_rounded,
                  onChanged: provider.changeNotifications,
                ),

                const SizedBox(height: 28),

                const _SectionTitle('Business'),

                if (StoreFlags.showExperimental)
                  _ActionTile(
                    title: 'Cashback Wallet',
                    subtitle: 'Check your cashback balance',
                    icon: Icons.savings_rounded,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CashbackScreen(),
                        ),
                      );
                    },
                  ),

                if (StoreFlags.includeAdmin)
                  FutureBuilder<bool>(
                    future: ProfileService.instance.isCurrentUserAdmin(),
                    builder: (context, snap) {
                      if (snap.data != true) return const SizedBox.shrink();
                      return _ActionTile(
                        title: 'admin.commandCenter'.tr(),
                        subtitle: 'admin.commandCenterSubtitle'.tr(),
                        icon: Icons.admin_panel_settings_rounded,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AdminCommandCenterScreen(),
                            ),
                          );
                        },
                      );
                    },
                  ),

                _ActionTile(
                  title: 'Privacy Policy',
                  subtitle: Environment.privacyPolicyUrl.isEmpty
                      ? 'Draft included in the app'
                      : 'Opens the hosted policy',
                  icon: Icons.privacy_tip_rounded,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.privacy),
                ),
                _ActionTile(
                  title: 'Terms of Use',
                  subtitle: Environment.termsUrl.isEmpty
                      ? 'Draft included in the app'
                      : 'Opens the hosted terms',
                  icon: Icons.gavel_rounded,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.terms),
                ),
                _ActionTile(
                  title: 'Community rules',
                  subtitle: 'What you can post',
                  icon: Icons.groups_rounded,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.communityRules),
                ),
                _ActionTile(
                  title: 'Blocked users',
                  subtitle: 'Unblock someone you hid',
                  icon: Icons.block_rounded,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const BlockedUsersScreen(),
                      ),
                    );
                  },
                ),

                _ActionTile(
                  title: 'About Ofertix',
                  subtitle: 'Version and support',
                  icon: Icons.info_rounded,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.about),
                ),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _HeaderCard({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.orange, Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.25),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 52),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white70, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        style: TextStyle(
          color: text,
          fontSize: 25,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = selected
        ? AppColors.orange
        : AppThemeColors.surface(context);
    final titleColor = selected ? Colors.white : AppThemeColors.text(context);
    final subtitleColor = selected
        ? Colors.white70
        : AppThemeColors.muted(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: selected ? AppColors.orange : AppThemeColors.border(context),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: selected ? Colors.white : AppColors.orange),
        title: Text(
          title,
          style: TextStyle(color: titleColor, fontWeight: FontWeight.w900),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: subtitleColor)),
        trailing: selected
            ? const Icon(Icons.check_circle, color: Colors.white)
            : null,
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final IconData icon;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppThemeColors.border(context)),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: SwitchListTile(
        value: value,
        activeThumbColor: AppColors.orange,
        onChanged: onChanged,
        secondary: Icon(icon, color: AppColors.orange),
        title: Text(
          title,
          style: TextStyle(color: text, fontWeight: FontWeight.w900),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: muted)),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppThemeColors.border(context)),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: AppColors.orange),
        title: Text(
          title,
          style: TextStyle(color: text, fontWeight: FontWeight.w900),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: muted)),
        trailing: Icon(
          Icons.chevron_right,
          color: isDark ? Colors.white54 : AppColors.lightGray,
        ),
      ),
    );
  }
}
