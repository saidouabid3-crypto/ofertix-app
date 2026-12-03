import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image/image.dart' as img;

import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import '../models/product.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Result of fitting a photo to the visual-search upload rules.
class PreparedPhoto {
  final Uint8List bytes;
  final String filename;
  final String mime;

  const PreparedPhoto({
    required this.bytes,
    required this.filename,
    required this.mime,
  });
}

/// Uploads a photo to `POST /api/visual-search` and returns catalog matches.
///
/// The multipart field is `image`. JPEG, PNG, and WebP are accepted, and the
/// file must stay under 5 MB. A 503 means vision or the catalog is not ready.
class ImageSearchApi {
  ImageSearchApi({ApiService? api, AuthService? auth})
    : _api = api ?? ApiService.instance,
      _auth = auth ?? AuthService.instance;

  static const int maxBytes = 5 * 1024 * 1024;

  static const String unavailableMessage =
      'Photo search is not available right now. Try searching by name, or check back later.';

  final ApiService _api;
  final AuthService _auth;

  Future<List<Product>> search({
    required Uint8List bytes,
    required String filename,
    String country = '',
  }) async {
    final photo = prepareUpload(bytes, filename);
    if (_auth.currentUser != null) {
      await _auth.ensureIdToken();
    }
    try {
      final decoded = await _api.postMultipart(
        ApiEndpoints.imageSearch,
        authorized: _auth.currentUser != null,
        fields: {
          'country': country.trim().isEmpty
              ? 'es'
              : country.trim().toLowerCase(),
          'limit': '20',
        },
        files: [
          http.MultipartFile.fromBytes(
            ApiEndpoints.imageSearchFileField,
            photo.bytes,
            filename: photo.filename,
            contentType: MediaType.parse(photo.mime),
          ),
        ],
      );
      return parseProducts(decoded);
    } on AppException catch (error) {
      throw friendlyError(error);
    }
  }

  /// Shrinks a photo until it is a JPEG, PNG, or WebP under [maxBytes].
  static PreparedPhoto prepareUpload(Uint8List bytes, String filename) {
    if (bytes.isEmpty) {
      throw const NetworkException(
        'Choose a photo first.',
        code: 'empty_image',
      );
    }
    final sniffed = sniffMime(bytes);
    if (sniffed != null && bytes.length <= maxBytes) {
      return PreparedPhoto(
        bytes: bytes,
        filename: _filenameFor(filename, sniffed),
        mime: sniffed,
      );
    }

    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw NetworkException(
        'Use a JPEG, PNG, or WebP photo under 5 MB.',
        code: bytes.length > maxBytes ? 'image_too_large' : 'invalid_type',
      );
    }

    var working = decoded;
    var quality = 85;
    while (quality >= 35) {
      final encoded = Uint8List.fromList(
        img.encodeJpg(working, quality: quality),
      );
      if (encoded.length <= maxBytes) {
        return PreparedPhoto(
          bytes: encoded,
          filename: _filenameFor(filename, 'image/jpeg'),
          mime: 'image/jpeg',
        );
      }
      quality -= 15;
      final nextWidth = working.width > 1600
          ? 1600
          : working.width > 1024
          ? 1024
          : (working.width * 0.7).round();
      if (nextWidth < 320 || nextWidth >= working.width) break;
      working = img.copyResize(working, width: nextWidth);
    }

    throw const NetworkException(
      'Photos must be under 5 MB.',
      code: 'image_too_large',
    );
  }

  static AppException friendlyError(AppException error) {
    final status = error is ServerException
        ? error.statusCode
        : error is NetworkException
        ? error.statusCode
        : null;
    if (status == 503) {
      return const NetworkException(
        unavailableMessage,
        statusCode: 503,
        code: 'visual_search_unavailable',
      );
    }
    return error;
  }

  static List<Product> parseProducts(dynamic decoded) {
    final map = JsonReaders.asMap(decoded);
    final raw = map == null ? decoded : (map['products'] ?? decoded);
    final products = <Product>[];
    for (final item in JsonReaders.asMapList(raw)) {
      try {
        products.add(Product.fromMap(item, item['id']?.toString() ?? ''));
      } catch (_) {
        continue;
      }
    }
    return products;
  }

  static String? sniffMime(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }

  static String _filenameFor(String filename, String mime) {
    final base = filename.trim().isEmpty
        ? 'photo'
        : filename.split('/').last.split('.').first;
    final ext = switch (mime) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    return '$base.$ext';
  }
}
