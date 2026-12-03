import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/validation/input_validators.dart';

void main() {
  test('checks email and password shape', () {
    expect(InputValidators.isEmail('a@b.co'), isTrue);
    expect(InputValidators.isEmail('not-an-email'), isFalse);
    expect(InputValidators.isEmail('a@b'), isFalse);
    expect(InputValidators.isPassword('12345'), isFalse);
    expect(InputValidators.isPassword('123456'), isTrue);
  });

  test('validates coupon drafts and prices', () {
    expect(
      InputValidators.couponDraft(title: 'ab', code: 'SAVE', store: 'Zara'),
      isNotNull,
    );
    expect(
      InputValidators.couponDraft(
        title: 'Summer sale',
        code: 'SAVE10',
        store: 'Zara',
        sourceUrl: 'javascript:alert(1)',
      ),
      isNotNull,
    );
    expect(
      InputValidators.couponDraft(
        title: 'Summer sale',
        code: 'SAVE10',
        store: 'Zara',
        sourceUrl: 'https://zara.example/sale',
      ),
      isNull,
    );
    expect(InputValidators.positivePrice('12,50'), 12.5);
    expect(InputValidators.positivePrice('0'), isNull);
    expect(InputValidators.positivePrice('free'), isNull);
  });
}
