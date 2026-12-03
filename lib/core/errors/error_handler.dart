import 'app_exception.dart';

class ErrorHandler {
  static String message(dynamic error) {
    if (error is AppException) return error.message;
    if (error is StateError) {
      final text = error.message.trim();
      if (text.isNotEmpty) return text;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
