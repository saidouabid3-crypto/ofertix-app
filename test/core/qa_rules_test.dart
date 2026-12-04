import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/ads/banner_session_cache.dart';
import 'package:ofertix/core/constants/category_labels.dart';
import 'package:ofertix/core/deals/verdict_display.dart';
import 'package:ofertix/core/localization/verdict_text.dart';
import 'package:ofertix/core/network/ai_language.dart';
import 'package:ofertix/core/network/locale_resolver.dart';
import 'package:ofertix/core/utils/discount_label.dart';
import 'package:ofertix/core/utils/image_utils.dart';
import 'package:ofertix/models/coupon_model.dart';
import 'package:ofertix/models/deal_verdict.dart';
import 'package:ofertix/models/price_truth_result.dart';
import 'package:ofertix/models/product.dart';

void main() {
  setUp(() {
    BannerSessionCache.instance.reset();
    LocaleResolver.instance.reset();
  });

  test('banners are fetched once per session key', () async {
    var calls = 0;
    Future<List<String>> load() async {
      calls++;
      return ['banner'];
    }

    final first = BannerSessionCache.instance.getOrLoad('home', load);
    final second = BannerSessionCache.instance.getOrLoad('home', load);
    expect(await first, ['banner']);
    expect(await second, ['banner']);
    expect(calls, 1);
    expect(await BannerSessionCache.instance.getOrLoad('home', load), ['banner']);
    expect(calls, 1);
  });

  test('an impression is recorded once per ad per session', () {
    expect(BannerSessionCache.instance.claimImpression('ad-1'), isTrue);
    expect(BannerSessionCache.instance.claimImpression('ad-1'), isFalse);
    expect(BannerSessionCache.instance.claimImpression('ad-2'), isTrue);
    expect(BannerSessionCache.instance.claimImpression('  '), isFalse);
  });

  test('product images upgrade http to https', () {
    expect(
      ImageUtils.secureImageUrl('http://www.dhresource.com/item.jpg'),
      'https://www.dhresource.com/item.jpg',
    );
    expect(
      ImageUtils.secureImageUrl('https://cdn.example.com/a.png'),
      'https://cdn.example.com/a.png',
    );
    final product = Product.fromMap({
      'name': 'Lamp',
      'image': 'http://www.dhresource.com/lamp.jpg',
      'newPrice': 12,
      'currency': r'US$',
    }, '1');
    expect(product.image, 'https://www.dhresource.com/lamp.jpg');
    expect(product.currency, 'USD');
  });

  test('category aliases become canonical search keys', () {
    expect(CategoryLabels.canonicalKey('casa y jardín'), 'home');
    expect(CategoryLabels.canonicalKey('coches'), 'cars');
    expect(CategoryLabels.canonicalKey('regalos'), 'gifts');
    expect(CategoryLabels.canonicalKey('joyería'), 'jewelry');
    expect(CategoryLabels.translationKey('phones'), 'categories.phones');
    expect(CategoryLabels.canonicalKey('not-a-real-category'), 'not-a-real-category');
  });

  test('discount labels gain a percent sign only when they are percents', () {
    expect(DiscountLabel.format('50'), '50%');
    expect(DiscountLabel.format('50%'), '50%');
    expect(DiscountLabel.format('10 EUR'), '10 EUR');
    expect(DiscountLabel.format('SAVE10'), 'SAVE10');
    expect(DiscountLabel.format(''), '');
  });

  test('the default coupon trust score stays hidden', () {
    final fallback = CouponModel.fromJson({
      'id': '1',
      'title': 'Summer',
      'store': 'Shop',
      'discount_label': '50',
    });
    expect(fallback.hasRealTrustScore, isFalse);

    final measured = CouponModel.fromJson({
      'id': '2',
      'title': 'Summer',
      'store': 'Shop',
      'trust_score': 80,
      'verified_works': 4,
    });
    expect(measured.hasRealTrustScore, isTrue);
  });

  test('a buy-now verdict is hidden when price truth is not verified', () {
    final verdict = DealVerdict.fromMap({
      'verdict': 'buy_now',
      'riskLevel': 'low',
      'reasons': [
        {'code': 'reasonable_discount', 'message': 'ok'},
      ],
    });
    expect(verdict.isSourced, isTrue);
    expect(
      VerdictDisplay.showDealVerdict(verdict, PriceTruthStatus.noHistory),
      isFalse,
    );
    expect(
      VerdictDisplay.showDealVerdict(verdict, PriceTruthStatus.realDeal),
      isTrue,
    );
    final empty = DealVerdict.fromMap({'verdict': 'buy_now'});
    expect(empty.isSourced, isFalse);
    expect(
      VerdictDisplay.showDealVerdict(empty, PriceTruthStatus.realDeal),
      isFalse,
    );
  });

  test('a raw ai_deal key is never treated as a label', () {
    expect(VerdictText.isRawKey('ai_deal.watch_price'), isTrue);
    expect(VerdictText.isRawKey('Watch the price'), isFalse);
  });

  test('AI requests carry the app language', () {
    LocaleResolver.instance.update(languageCode: 'ar');
    expect(AiLanguage.resolve('auto'), 'ar');
    expect(
      AiLanguage.withLang('/api/ai/card-verdict', 'fr'),
      '/api/ai/card-verdict?lang=fr',
    );
    expect(
      AiLanguage.withLang('/api/products/1/deal-verdict?country=ES', 'en'),
      contains('lang=en'),
    );
  });
}
