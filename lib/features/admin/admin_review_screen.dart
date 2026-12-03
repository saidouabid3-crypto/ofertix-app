import 'package:flutter/material.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';

/// Unified moderation queue. Only reachable from the admin command center,
/// which itself is compiled behind INCLUDE_ADMIN.
class AdminReviewScreen extends StatefulWidget {
  const AdminReviewScreen({super.key});

  @override
  State<AdminReviewScreen> createState() => _AdminReviewScreenState();
}

class _AdminReviewScreenState extends State<AdminReviewScreen> {
  static const _queues = ['coupons', 'stores', 'user-deals'];

  String _queue = 'coupons';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.ensureIdToken();
      final response = await ApiService.instance.get(
        ApiEndpoints.adminReview,
        authorized: true,
        queryParameters: {'queue': _queue},
      );
      if (!mounted) return;
      setState(() {
        _items = _itemsFrom(response);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  List<Map<String, dynamic>> _itemsFrom(dynamic response) {
    dynamic raw = response;
    if (response is Map) {
      raw =
          response['items'] ??
          response['results'] ??
          response['data'] ??
          response;
      if (raw is Map) {
        raw = raw['items'] ?? raw['results'] ?? const [];
      }
    }
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _decide(Map<String, dynamic> item, String action) async {
    final id =
        (item['id'] ?? item['itemId'] ?? item['couponId'] ?? item['storeId'])
            ?.toString();
    if (id == null || id.isEmpty) return;
    try {
      await AuthService.instance.ensureIdToken();
      await ApiService.instance.post(
        '${ApiEndpoints.adminReview}/$_queue/${Uri.encodeComponent(id)}',
        authorized: true,
        body: {'action': action},
      );
      if (!mounted) return;
      setState(() => _items.remove(item));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              for (final queue in _queues)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(queue),
                    selected: _queue == queue,
                    onSelected: (_) {
                      setState(() => _queue = queue);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.orange),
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
    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'Nothing waiting in this queue.',
          style: TextStyle(color: AppColors.gray),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _items[index];
        final title =
            (item['title'] ??
                    item['name'] ??
                    item['code'] ??
                    item['id'] ??
                    'Item')
                .toString();
        final subtitle =
            (item['store'] ?? item['description'] ?? item['status'] ?? '')
                .toString();
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: AppColors.gray)),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _decide(item, 'approve'),
                    child: const Text('Approve'),
                  ),
                  TextButton(
                    onPressed: () => _decide(item, 'reject'),
                    child: const Text('Reject'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
