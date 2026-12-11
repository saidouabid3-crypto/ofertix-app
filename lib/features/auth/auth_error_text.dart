import 'package:easy_localization/easy_localization.dart';

import '../../core/errors/auth_failure.dart';
import '../../core/errors/error_handler.dart';

/// Snackbar text for a sign-in, registration, or password-reset failure.
String authErrorText(Object error) {
  final key = authErrorKey(error);
  if (key != null) return key.tr();
  return ErrorHandler.message(error);
}
