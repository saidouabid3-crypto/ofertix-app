import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../services/account_api.dart';
import '../../services/auth_service.dart';
import '../../services/push_identity_service.dart';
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
    final user = AuthService.instance.currentUser;
    final email = user?.email?.trim() ?? '';
    if (user == null || email.isEmpty) {
      _snack('Sign in with email before deleting this account.');
      return;
    }
    if (_password.text.length < 6) {
      _snack('Enter your password to confirm.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This removes your Alvenook account and asks the server to delete your data. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: _password.text,
      );
      await user.reauthenticateWithCredential(credential);
      await AccountApi().deleteAccount();
      await user.delete();
      await PushIdentityService.instance.login(null);
      await AuthService.instance.logout();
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
        title: const Text('Delete account'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Enter your password. We delete the account on the server first, then remove the sign-in on this phone.',
            style: TextStyle(color: text, height: 1.4),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: _busy ? null : _delete,
            child: Text(_busy ? 'Deleting...' : 'Delete my account'),
          ),
        ],
      ),
    );
  }
}
