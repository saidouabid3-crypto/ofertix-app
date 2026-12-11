import '../../core/errors/app_exception.dart';

/// Keys only: never show raw API/provider errors or auth details to the user.
String reelUploadErrorKey(Object error) {
  if (error is TimeoutAppException) return 'reels.uploadTimeout';
  if (error is UnauthorizedException) return 'reels.signInToUpload';
  if (error is ForbiddenException) return 'reels.uploadForbidden';
  if (error is NetworkException) {
    return switch (error.statusCode) {
      401 => 'reels.signInToUpload',
      403 => 'reels.uploadForbidden',
      413 => 'reels.videoTooLarge',
      400 || 415 || 422 => 'reels.uploadInvalid',
      502 || 503 => 'reels.storageUnavailable',
      _ => 'reels.uploadError',
    };
  }
  if (error is AppException && error.code == 'invalid_reel_upload_response') {
    // The response didn't confirm creation; don't suggest an immediate retry.
    return 'reels.uploadUnconfirmed';
  }
  if (error is AppException && error.code == 'invalid_reel_video') {
    return 'reels.invalidVideo';
  }
  return 'reels.uploadError';
}

String reelUploadReceiptKey(String status) =>
    switch (status.trim().toLowerCase()) {
      'approved' => 'reels.uploadPublished',
      'pending' => 'reels.uploadPending',
      _ => 'reels.uploadReceived',
    };
