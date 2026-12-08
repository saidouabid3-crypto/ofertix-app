import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/models/coupon_model.dart';

void main() {
  test('copies a code the description already names', () {
    final coupon = CouponModel.fromJson({
      'id': 'oppo',
      'title': 'OPPO X9 Pro Code - PROSALES06',
      'code': null,
      'store': 'OPPO',
      'description':
          'Use the code “PROSALES06” to save €150. Usa el código “PROSALES06” para ahorrar 150 €.',
      'currency': 'EUR',
      'trust_score': 50,
    });

    expect(coupon.copyableCodes, ['PROSALES06']);
    expect(coupon.hasRealTrustScore, isFalse);
  });

  test('reads every labeled code and ignores an unlabeled title', () {
    expect(
      CouponModel.explicitCodes(
        'Save \$6 on orders over \$50 using coupon DH2026DECSAVE6 at DHgate.',
      ),
      ['DH2026DECSAVE6'],
    );
    expect(
      CouponModel.explicitCodes(
        'Enjoy \$600-\$35 With Coupon "DH202435OFFDEC" at Dhgate.com',
      ),
      ['DH202435OFFDEC'],
    );
    expect(
      CouponModel.explicitCodes(
        '10% OFF | Code: FS10 15% OFF 100 USD+ | Code: FS15 20% OFF 140 USD+ | Code: FS20',
      ),
      ['FS10', 'FS15', 'FS20'],
    );
    expect(
      CouponModel.explicitCodes(
        'New customer first order extra 10% off code: KNEW',
      ),
      ['KNEW'],
    );

    final unlabeled = CouponModel.fromJson({
      'title': 'AFF20',
      'description': 'Extra 20% off sitewide',
      'store': 'Kollyy',
      'code': null,
    });
    expect(unlabeled.copyableCodes, isEmpty);
  });
}
