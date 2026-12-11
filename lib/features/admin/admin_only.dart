import 'package:flutter/widgets.dart';

import '../../services/admin_access_service.dart';
import '../../services/auth_service.dart';

/// Keeps the access check stable across rebuilds and discards results from
/// the previous account before showing any admin entry points.
class AdminOnly extends StatefulWidget {
  const AdminOnly({
    super.key,
    required this.builder,
    this.denied = const SizedBox.shrink(),
    this.pending = const SizedBox.shrink(),
    this.sessions,
    this.sessionUid,
    this.checkAccess,
  });

  final WidgetBuilder builder;
  final Widget denied;
  final Widget pending;
  final Stream<String?>? sessions;
  final String? Function()? sessionUid;
  final Future<bool> Function(String uid)? checkAccess;

  @override
  State<AdminOnly> createState() => _AdminOnlyState();
}

class _AdminOnlyState extends State<AdminOnly> {
  late final _authStream =
      widget.sessions ??
      AuthService.instance.authStateChanges().map((u) => u?.uid);

  String? _checkedUid;
  Future<bool>? _decision;

  String? _sessionUid() {
    final override = widget.sessionUid;
    return override != null ? override() : AuthService.instance.currentUserId;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _authStream,
      initialData: _sessionUid(),
      builder: (context, session) {
        final uid = session.data;
        if (uid != _checkedUid) {
          _checkedUid = uid;
          _decision = uid == null
              ? null
              : widget.checkAccess?.call(uid) ??
                    AdminAccessService.instance.canAccess(expectedUid: uid);
        }
        if (_decision == null || uid == null || uid != _sessionUid()) {
          return widget.denied;
        }
        return FutureBuilder<bool>(
          key: ValueKey(uid),
          future: _decision,
          builder: (context, snapshot) {
            if (uid != _sessionUid()) return widget.denied;
            if (snapshot.connectionState != ConnectionState.done) {
              return widget.pending;
            }
            return snapshot.data == true
                ? widget.builder(context)
                : widget.denied;
          },
        );
      },
    );
  }
}
