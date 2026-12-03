import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/navigation/app_router.dart';
import 'package:ofertix/widgets/load_error_view.dart';

void main() {
  testWidgets('unknown routes explain the miss instead of restarting splash', (
    tester,
  ) async {
    final generated = AppRouter.onGenerateRoute(
      const RouteSettings(name: '/this-page-does-not-exist'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              (generated as MaterialPageRoute<void>).builder(context),
        ),
      ),
    );

    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text('Back to home'), findsOneWidget);
    expect(find.text('Ofertix'), findsNothing);
  });

  testWidgets('error view retries when tapped', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadErrorView(
            message: 'Could not load deals',
            retryLabel: 'Try again',
            onRetry: () => taps += 1,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Try again'));
    expect(taps, 1);
  });
}
