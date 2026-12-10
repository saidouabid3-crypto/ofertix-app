import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/block_service.dart';
import '../../widgets/alvenook_app_bar.dart';

/// People the signed-in user has blocked. Unblock calls
/// `DELETE /api/moderation/blocks/{userId}`.
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  bool _loading = true;
  String? _error;
  List<String> _ids = [];
  String? _loadedFor;
  StreamSubscription<User?>? _authChanges;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _authChanges = AuthService.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != _loadedFor) _load();
    });
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = AuthService.instance.currentUserId;
    final load = ++_loadVersion;
    setState(() {
      _loadedFor = uid;
      _ids = [];
      _loading = true;
      _error = null;
    });
    try {
      final ids = await BlockService.instance.blockedIds();
      if (!mounted ||
          load != _loadVersion ||
          uid != AuthService.instance.currentUserId) {
        return;
      }
      setState(() {
        _ids = ids.toList()..sort();
        _loading = false;
      });
    } catch (error) {
      if (!mounted ||
          load != _loadVersion ||
          uid != AuthService.instance.currentUserId) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _unblock(String userId) async {
    final uid = AuthService.instance.currentUserId;
    if (uid == null || uid != _loadedFor) return;
    try {
      await BlockService.instance.unblock(userId);
      if (!mounted || uid != AuthService.instance.currentUserId) return;
      setState(() => _ids.remove(userId));
    } catch (error) {
      if (!mounted || uid != AuthService.instance.currentUserId) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = AuthService.instance.currentUserId != null;
    return Scaffold(
      backgroundColor: AppThemeColors.background(context),
      appBar: AlvenookAppBar(
        backgroundColor: AppColors.card,
        title: const Text(
          'Blocked users',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: IconThemeData(color: AppThemeColors.text(context)),
      ),
      body: _body(signedIn),
    );
  }

  Widget _body(bool signedIn) {
    if (!signedIn) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Sign in to manage blocked people.',
            style: TextStyle(color: AppThemeColors.muted(context)),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (_loading || _loadedFor != AuthService.instance.currentUserId) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.brand),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_ids.isEmpty) {
      return Center(
        child: Text(
          'You have not blocked anyone.',
          style: TextStyle(color: AppThemeColors.muted(context)),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _ids.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final id = _ids[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Icon(Icons.block_rounded, color: AppThemeColors.muted(context)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(id, style: const TextStyle(color: Colors.white)),
              ),
              TextButton(
                onPressed: () => _unblock(id),
                child: const Text('Unblock'),
              ),
            ],
          ),
        );
      },
    );
  }
}
