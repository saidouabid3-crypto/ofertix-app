import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/security/link_validator.dart';

void main() {
  test('accepts normal http and https links', () {
    expect(LinkValidator.isSafeHttpUrl('https://shop.example/item'), isTrue);
    expect(LinkValidator.isSafeHttpUrl('http://shop.example/item'), isTrue);
  });

  test('rejects scripts, files, and credential phishing links', () {
    expect(LinkValidator.isSafeHttpUrl('javascript:alert(1)'), isFalse);
    expect(LinkValidator.isSafeHttpUrl('data:text/html,hi'), isFalse);
    expect(LinkValidator.isSafeHttpUrl('file:///etc/passwd'), isFalse);
    expect(
      LinkValidator.isSafeHttpUrl('https://user:pass@evil.example'),
      isFalse,
    );
    expect(LinkValidator.isSafeHttpUrl('https://'), isFalse);
    expect(LinkValidator.isSafeHttpUrl(''), isFalse);
  });
}
