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
import '../../widgets/alvenook_app_bar.dart';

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
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            );
          }

          return Scaffold(
            backgroundColor: background,
            appBar: AlvenookAppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: text,
              title: Text('settings.screenTitle'.tr()),
            ),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _HeaderCard(
                  title: 'settings.headerTitle'.tr(),
                  subtitle: 'settings.headerSubtitle'.tr(),
                  icon: Icons.settings_rounded,
                ),

                const SizedBox(height: 28),

                _SectionTitle('settings.language'.tr()),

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

                _SectionTitle('settings.country'.tr()),

                ...AppCountries.supported.map((country) {
                  final selected = provider.country == country['code'];

                  return _OptionTile(
                    title: 'countries.${country['code']}'.tr(),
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

                _SectionTitle('settings.preferences'.tr()),

                _SwitchTile(
                  title: 'settings.darkMode'.tr(),
                  subtitle: 'settings.darkModeSubtitle'.tr(),
                  value: isDark,
                  icon: Icons.dark_mode_rounded,
                  onChanged: (value) async {
                    await context.read<ThemeProvider>().toggleTheme(value);
                    await provider.changeTheme(value);
                  },
                ),

                _SwitchTile(
                  title: 'settings.notifications'.tr(),
                  subtitle: 'settings.notificationsSubtitle'.tr(),
                  value: provider.notificationsEnabled,
                  icon: Icons.notifications_active_rounded,
                  onChanged: provider.changeNotifications,
                ),

                const SizedBox(height: 28),

                _SectionTitle('settings.business'.tr()),

                if (StoreFlags.showExperimental)
                  _ActionTile(
                    title: 'settings.cashback'.tr(),
                    subtitle: 'settings.cashbackSubtitle'.tr(),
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
                  title: 'settings.privacy'.tr(),
                  subtitle: Environment.privacyPolicyUrl.isEmpty
                      ? 'settings.privacyDraft'.tr()
                      : 'settings.privacyHosted'.tr(),
                  icon: Icons.privacy_tip_rounded,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.privacy),
                ),
                _ActionTile(
                  title: 'settings.terms'.tr(),
                  subtitle: Environment.termsUrl.isEmpty
                      ? 'settings.termsDraft'.tr()
                      : 'settings.termsHosted'.tr(),
                  icon: Icons.gavel_rounded,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.terms),
                ),
                _ActionTile(
                  title: 'settings.community'.tr(),
                  subtitle: 'settings.communitySubtitle'.tr(),
                  icon: Icons.groups_rounded,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.communityRules),
                ),
                _ActionTile(
                  title: 'settings.blocked'.tr(),
                  subtitle: 'settings.blockedSubtitle'.tr(),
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
                  title: 'settings.about'.tr(),
                  subtitle: 'settings.aboutSubtitle'.tr(),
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
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.brand, size: 28),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppThemeColors.text(context),
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppThemeColors.muted(context),
                    height: 1.4,
                  ),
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
          fontSize: 17,
          fontWeight: FontWeight.w700,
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
    final surface = AppThemeColors.surface(context);
    final titleColor = AppThemeColors.text(context);
    final subtitleColor = AppThemeColors.muted(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.brand : AppThemeColors.border(context),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: selected ? AppColors.brand : AppThemeColors.muted(context)),
        title: Text(
          title,
          style: TextStyle(color: titleColor, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: subtitleColor)),
        trailing: selected
            ? const Icon(Icons.check_circle, color: AppColors.brand)
            : null,
      ),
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
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppThemeColors.surface(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppThemeColors.border(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SwitchListTile(
        value: value,
        activeThumbColor: AppColors.brand,
        onChanged: onChanged,
        secondary: Icon(icon, color: AppColors.orange),
        title: Text(
          title,
          style: TextStyle(color: text, fontWeight: FontWeight.w900),
        ),
        subtitle: Text(subtitle, style: TextStyle(color: muted)),
      ),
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
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppThemeColors.surface(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppThemeColors.border(context)),
        ),
        clipBehavior: Clip.antiAlias,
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
          color: AppThemeColors.muted(context),
        ),
      ),
      ),
    );
  }
}
