import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/config/api_endpoints.dart';
import 'package:ofertix/models/user_profile_model.dart';
import 'package:ofertix/services/ad_service.dart';
import 'package:ofertix/services/profile_service.dart';

void main() {
  test('profile updates only touch the fields the rules allow', () {
    final profile = UserProfileModel.empty(uid: 'u1', email: 'a@b.co');
    final update = profile.toUpdateMap();
    expect(update.keys.toSet(), UserProfileModel.updateFields);
    expect(update.containsKey('photo_url'), isFalse);
    expect(update.containsKey('role'), isFalse);
    expect(update.containsKey('coins'), isFalse);
  });

  test('usernames match the published pattern', () {
    expect(ProfileService.isValidUsername('ana_1'), isTrue);
    expect(ProfileService.isValidUsername('ab'), isFalse);
    expect(ProfileService.isValidUsername('Ana'), isFalse);
    expect(ProfileService.isValidUsername('a-b'), isFalse);
  });

  test('banners come from the public list, not a client write', () {
    final banners = AdService.bannersFromResponse({
      'items': [
        {
          'id': 'ad1',
          'title': 'Sale',
          'trackingLink': 'https://shop.example/deal',
          'placement': 'home_top',
          'isActive': true,
        },
      ],
      'count': 1,
    });
    expect(banners.single.id, 'ad1');
    expect(ApiEndpoints.adsBanners, '/ads/banners');
    expect(ApiEndpoints.adminAds, '/admin/ads');
    expect(ApiEndpoints.adminAd('ad 1'), '/admin/ads/ad%201');
    expect(ApiEndpoints.profileFollow('uid'), '/profiles/uid/follow');
    expect(ApiEndpoints.moderationBlocks, '/api/moderation/blocks');
  });
}
