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
}
