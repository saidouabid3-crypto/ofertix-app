import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import '../models/smart_reel_model.dart';
import 'api_service.dart';
import 'auth_service.dart';

class ReelsUploadResult {
  final String cloudinaryPublicId;
  final String videoUrlOriginal;
  final String videoUrlOptimized;
  final String thumbnailUrl;
  final int durationSeconds;

  const ReelsUploadResult({
    required this.cloudinaryPublicId,
    required this.videoUrlOriginal,
    required this.videoUrlOptimized,
    required this.thumbnailUrl,
    required this.durationSeconds,
  });

  factory ReelsUploadResult.fromJson(Map<String, dynamic> json) {
    return ReelsUploadResult(
      cloudinaryPublicId: json['cloudinaryPublicId']?.toString() ?? '',
      videoUrlOriginal: json['videoUrlOriginal']?.toString() ?? '',
      videoUrlOptimized: json['videoUrlOptimized']?.toString() ?? '',
      thumbnailUrl: json['thumbnailUrl']?.toString() ?? '',
      durationSeconds:
          int.tryParse(json['durationSeconds']?.toString() ?? '0') ?? 0,
    );
  }
}

/// Uploads a video through `POST /smart-reels/upload`.
///
/// `/api/reels/upload-video` is not implemented. This call creates a reel
/// and returns the hosted video and thumbnail URLs.
class ReelsUploadService {
  const ReelsUploadService();

  static const int maxVideoBytes = 80 * 1024 * 1024;

  Future<ReelsUploadResult> uploadVideo(File file) async {
    final length = await file.length();
    if (length <= 0) {
      throw const NetworkException(
        'Choose a video file first.',
        code: 'empty_video',
      );
    }
    if (length > maxVideoBytes) {
      throw const NetworkException(
        'Videos must be 80 MB or smaller.',
        code: 'video_too_large',
      );
    }

    await AuthService.instance.ensureIdToken();
    final filename = file.uri.pathSegments.isEmpty
        ? 'video.mp4'
        : file.uri.pathSegments.last;

    final decoded = await ApiService.instance.postMultipart(
      ApiEndpoints.smartReelsUpload,
      authorized: true,
      fields: {
        'title': filename,
        'description': 'Ad video',
        'store': 'Alvenook',
        'current_price': '1',
        'currency': 'EUR',
      },
      files: [
        await http.MultipartFile.fromPath(
          'video',
          file.path,
          filename: filename,
          contentType: _videoType(file.path),
        ),
      ],
    );

    final map = JsonReaders.asMap(decoded);
    if (map == null) {
      throw const NetworkException(
        'The server returned an unexpected upload.',
        code: 'bad_payload',
      );
    }
    final reel = SmartReelModel.fromJson(map);
    final videoUrl = reel.bestVideoUrl;
    if (videoUrl.isEmpty) {
      throw const NetworkException(
        'The upload finished without a video URL.',
        code: 'missing_video_url',
      );
    }
    return ReelsUploadResult(
      cloudinaryPublicId: reel.id,
      videoUrlOriginal: reel.videoMp4Url,
      videoUrlOptimized: videoUrl,
      thumbnailUrl: reel.thumbnailUrl,
      durationSeconds: 0,
    );
  }

  MediaType _videoType(String path) {
    final ext = path.split('.').last.toLowerCase();
    const types = {
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      'webm': 'video/webm',
      'mkv': 'video/x-matroska',
    };
    return MediaType.parse(types[ext] ?? 'video/mp4');
  }
}
