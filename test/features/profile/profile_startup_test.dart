import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/profile/profile_provider.dart';
import 'package:ofertix/features/profile/profile_repository.dart';
import 'package:ofertix/models/user_profile_model.dart';

class _LocalSettings extends ProfileRepository {
  @override
  Future<String> getCountry() async => 'es';

  @override
  Future<String> getCurrency() async => 'EUR';
}

void main() {
  test('remote profile errors do not trap the user on a spinner', () async {
    final provider = ProfileProvider(
      repository: _LocalSettings(),
      loadProfile: () async => throw StateError('offline'),
    );
    addTearDown(provider.dispose);
    await provider.initialize();
    expect(provider.isLoading, isFalse);
    expect(provider.country, 'es');
    expect(provider.currency, 'EUR');
    expect(provider.profile, isNull);
  });

  test('late load completion is safe after the screen closes', () async {
    final load = Completer<UserProfileModel?>();
    final provider = ProfileProvider(
      repository: _LocalSettings(),
      loadProfile: () => load.future,
    );
    final run = provider.initialize();
    provider.dispose();
    load.complete(null);
    await run;
    expect(provider.isLoading, isFalse);
  });
}
