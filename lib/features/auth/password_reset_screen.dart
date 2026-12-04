import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/input_validators.dart';
import '../../services/auth_service.dart';
import '../../widgets/alvenook_app_bar.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _email = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!InputValidators.isEmail(email)) {
      _snack('Enter the email on your account.');
      return;
    }
    setState(() => _sending = true);
    try {
      await AuthService.instance.resetPassword(email: email);
      if (!mounted) return;
      _snack('Check your email for a reset link.');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      _snack(ErrorHandler.message(error));
    } finally {
      if (mounted) setState(() => _sending = false);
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
        title: const Text('Reset password'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'We will email you a link to choose a new password.',
            style: TextStyle(color: text, height: 1.4),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: Text(_sending ? 'Sending...' : 'Send reset link'),
          ),
        ],
      ),
    );
  }
}
