import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Prompts for the policy version actually served by the account API.
/// No acceptance is cached on the device or inferred from registration.
Future<bool> confirmContributionRules(BuildContext context) async {
  final auth = AuthService.instance;
  final user = auth.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('profile.loginRequired'.tr())));
    return false;
  }
  final uid = user.uid;
  const endpoint = '/api/account/community-acceptance';
  Map? dataOf(dynamic value) {
    if (value is! Map) return null;
    return value['data'] is Map ? value['data'] as Map : value;
  }

  try {
    final token = (await user.getIdToken())?.trim() ?? '';
    if (!context.mounted || auth.currentUserId != uid || token.isEmpty) {
      return false;
    }
    final headers = {HttpHeaders.authorizationHeader: 'Bearer $token'};
    final response = dataOf(
      await ApiService.instance.get(endpoint, extraHeaders: headers),
    );
    if (!context.mounted || auth.currentUserId != uid) return false;
    final version = response?['version'];
    if (version is! String || version.isEmpty) {
      throw StateError('Missing community rules version');
    }
    if (response?['accepted'] == true) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('launch.communityRules'.tr()),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('contribution.reviewRules'.tr()),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext)
                      .pushNamed(AppRoutes.communityRules);
                },
                child: Text('launch.communityRules'.tr()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('contribution.acceptRules'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted || auth.currentUserId != uid) {
      return false;
    }
    final result = dataOf(
      await ApiService.instance.post(
        endpoint,
        extraHeaders: headers,
        body: {'version': version},
      ),
    );
    if (!context.mounted || auth.currentUserId != uid) return false;
    if (result?['accepted'] != true || result?['version'] != version) {
      throw StateError('Community rules were not accepted');
    }
    return true;
  } catch (_) {
    if (context.mounted && auth.currentUserId == uid) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('common.saveFailed'.tr())));
    }
    return false;
  }
}
