import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/startup/startup_guard.dart';

void main() {
  test('a hanging startup step is skipped', () async {
    final result = await runStartupStep<int>(
      Future<int>.delayed(const Duration(seconds: 5), () => 1),
      timeout: const Duration(milliseconds: 30),
    );
    expect(result, isNull);
  });

  test('a failing startup step is skipped', () async {
    final result = await runStartupStep<int>(
      Future<int>.error(StateError('offline')),
      timeout: const Duration(seconds: 1),
    );
    expect(result, isNull);
  });

  test('a finished startup step returns its value', () async {
    final result = await runStartupStep<int>(
      Future<int>.value(7),
      timeout: const Duration(seconds: 1),
    );
    expect(result, 7);
  });
}
