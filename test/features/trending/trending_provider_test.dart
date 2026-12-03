import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/features/trending/trending_provider.dart';
import 'package:ofertix/models/product.dart';

void main() {
  test('clears the spinner when the trending stream fails', () async {
    final provider = TrendingProvider(
      load: (_) => Stream<List<Product>>.error(
        const NetworkException(
          'No internet connection. Please try again.',
          code: 'offline',
        ),
      ),
    );

    await provider.initialize();
    await pumpEventQueue();

    expect(provider.isLoading, isFalse);
    expect(provider.products, isEmpty);
    expect(provider.errorMessage, contains('internet'));
    provider.dispose();
  });
}
