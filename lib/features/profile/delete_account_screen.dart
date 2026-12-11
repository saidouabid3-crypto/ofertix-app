import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/config/environment.dart';
import '../../core/errors/app_exception.dart';
import '../../core/errors/error_handler.dart';
import '../../core/security/safe_url_launcher.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../services/account_api.dart';
import '../../services/auth_service.dart';
import '../../widgets/alvenook_app_bar.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    final user = AuthService.instance.currentUser;
    final email = user?.email?.trim() ?? '';
    if (user == null || email.isEmpty) {
      _snack('account.deleteNeedEmail'.tr());
      return;
    }
    final password = _password.text;
    if (password.length < 6) {
      _snack('account.deleteNeedPassword'.tr());
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('account.deleteConfirmTitle'.tr()),
        content: Text('account.deleteConfirmBody'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('account.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('account.delete'.tr()),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    if (AuthService.instance.currentUserId != user.uid) {
      _snack('account.deleteNeedEmail'.tr());
      return;
    }
    setState(() => _busy = true);
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      final reauthenticated = await user.reauthenticateWithCredential(
        credential,
      );
      final verifiedUser = reauthenticated.user;
      if (verifiedUser?.uid != user.uid ||
          AuthService.instance.currentUserId != user.uid) {
        throw const UnauthorizedException('Please confirm your sign-in again.');
      }
      final freshIdToken = await verifiedUser!.getIdToken(true);
      if (AuthService.instance.currentUserId != user.uid) {
        throw const UnauthorizedException('Please confirm your sign-in again.');
      }
      await AccountApi().deleteAccount(freshIdToken: freshIdToken ?? '');
      if (AuthService.instance.currentUserId == user.uid) {
        await AuthService.instance.logout();
      }
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
    } catch (error) {
      if (!mounted) return;
      _snack(ErrorHandler.message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final background = AppThemeColors.background(context);
    final text = AppThemeColors.text(context);
    return Scaffold(
      backgroundColor: background,
      appBar: AlvenookAppBar(
        backgroundColor: background,
        foregroundColor: text,
        title: Text('account.deleteTitle'.tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'account.deleteBody'.tr(),
            style: TextStyle(color: text, height: 1.4),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => SafeUrlLauncher.open(
              Environment.deleteAccountFor(
                languageCode: context.locale.languageCode,
              ),
            ),
            child: Text(
              Environment.deleteAccountFor(
                languageCode: context.locale.languageCode,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(labelText: 'account.password'.tr()),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: _busy ? null : _delete,
            child: Text(
              _busy ? 'account.deleting'.tr() : 'account.deleteButton'.tr(),
            ),
          ),
        ],
      ),
    );
  }
}
