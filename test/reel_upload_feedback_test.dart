import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/features/smart_reels/reel_upload_feedback.dart';

void main() {
  test('pending submission is never described as published', () {
    expect(reelUploadReceiptKey('pending'), 'reels.uploadPending');
    expect(reelUploadReceiptKey(' Approved '), 'reels.uploadPublished');
    expect(reelUploadReceiptKey(''), 'reels.uploadReceived');
  });

  test('upload results use specific safe feedback', () {
    final cases = <Object, String>{
      const UnauthorizedException('private token info'): 'signInToUpload',
      const NetworkException('bad bearer', statusCode: 401): 'signInToUpload',
      const NetworkException('forbidden', statusCode: 403): 'uploadForbidden',
      const NetworkException('oversize', statusCode: 413): 'videoTooLarge',
      const NetworkException('failing validation', statusCode: 422):
          'uploadInvalid',
      const ServerException('provider data', statusCode: 502):
          'storageUnavailable',
      const ServerException('provider data', statusCode: 503):
          'storageUnavailable',
      const TimeoutAppException('slow response'): 'uploadTimeout',
      const AppException('bad reply', code: 'invalid_reel_upload_response'):
          'uploadUnconfirmed',
      const AppException('empty video', code: 'invalid_reel_video'):
          'invalidVideo',
    };
    for (final entry in cases.entries) {
      expect(reelUploadErrorKey(entry.key), 'reels.${entry.value}');
    }
  });

  test('publishing and moderation feedback exists in all seven locales', () {
    for (final lang in ['ar', 'de', 'en', 'es', 'fr', 'it', 'pt']) {
      final entries =
          jsonDecode(File('assets/lang/$lang.json').readAsStringSync())
              as Map<String, dynamic>;
      for (final key in [
        'videoTooLarge',
        'invalidVideo',
        'invalidOldPrice',
        'signInToUpload',
        'uploadForbidden',
        'storageUnavailable',
        'uploadInvalid',
        'uploadTimeout',
        'uploadUnconfirmed',
        'uploading',
        'submitForReview',
        'uploadPending',
        'uploadPublished',
        'uploadReceived',
      ]) {
        expect(entries['reels.$key'], isA<String>(), reason: '$lang $key');
      }
    }
  });
}
