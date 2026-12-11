import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/notifications/push_product_route.dart';

void main() {
  test('reads a product id from flat and OneSignal payloads', () {
    expect(productIdFromPushData({'product_id': 'p1'}), 'p1');
    expect(productIdFromPushData({'productId': 'p2'}), 'p2');
    expect(
      productIdFromPushData({
        'additionalData': {'product_id': 'p3'},
      }),
      'p3',
    );
    expect(
      productIdFromPushData({
        'custom': {
          'i': 'notification',
          'a': {'productId': 'p4'},
        },
      }),
      'p4',
    );
    expect(
      productIdFromPushData({
        'custom': jsonEncode({
          'a': {'product_id': 'p5'},
        }),
      }),
      'p5',
    );
    expect(productIdFromPushData({'type': 'message'}), isNull);
    expect(productIdFromPushData({'product_id': '  '}), isNull);
  });
  test('scoped pushes cannot display or open under another account', () {
    final queued = {'recipientUid': 'account-a', 'productId': 'item'};
    expect(pushBelongsToAccount(queued, 'account-a'), isTrue);
    expect(pushBelongsToAccount(queued, 'account-b'), isFalse);
    expect(pushBelongsToAccount(queued, null), isFalse);
    final wrapped = {'custom': '{"a":{"recipientUid":"account-a"}}'};
    expect(pushBelongsToAccount(wrapped, 'account-a'), isTrue);
    expect(pushBelongsToAccount(wrapped, 'account-b'), isFalse);
    expect(pushBelongsToAccount({...queued, ...wrapped}, 'account-a'), isTrue);
    expect(
      pushBelongsToAccount({
        ...queued,
        'additionalData': {'recipientUid': 'other'},
      }, 'account-a'),
      isFalse,
    );
    expect(pushBelongsToAccount({'productId': 'legacy'}, null), isTrue);
  });
}
