/// Runs one startup step and gives up if it hangs or throws.
///
/// Launch must reach `runApp` even when Firebase, notifications, or the
/// network never answer. A null result means the step was skipped.
Future<T?> runStartupStep<T>(
  Future<T> action, {
  Duration timeout = const Duration(seconds: 8),
}) async {
  try {
    return await action.timeout(timeout);
  } catch (_) {
    return null;
  }
}
