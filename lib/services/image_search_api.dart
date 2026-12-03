import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import '../models/product.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Uploads a photo and returns catalog products that look like it.
///
/// The route is [ApiEndpoints.imageSearch]. The file field is
/// [ApiEndpoints.imageSearchFileField].
class ImageSearchApi {
  ImageSearchApi({ApiService? api, AuthService? auth})
    : _api = api ?? ApiService.instance,
      _auth = auth ?? AuthService.instance;

  static const int maxBytes = 8 * 1024 * 1024;

  final ApiService _api;
  final AuthService _auth;

  Future<List<Product>> search({
    required Uint8List bytes,
    required String filename,
    String country = '',
  }) async {
    if (bytes.isEmpty) {
      throw const NetworkException(
        'Choose a photo first.',
        code: 'empty_image',
      );
    }
    if (bytes.length > maxBytes) {
      throw const NetworkException(
        'Photos must be 8 MB or smaller.',
        code: 'image_too_large',
      );
    }
    final mime = _mime(filename);
    if (mime == null) {
      throw const NetworkException(
        'Use a JPEG, PNG, or WebP photo.',
        code: 'invalid_type',
      );
    }

    await _auth.ensureIdToken();
    final decoded = await _api.postMultipart(
      ApiEndpoints.imageSearch,
      authorized: true,
      fields: {
        if (country.trim().isNotEmpty) 'country': country.trim().toLowerCase(),
      },
      files: [
        http.MultipartFile.fromBytes(
          ApiEndpoints.imageSearchFileField,
          bytes,
          filename: filename,
          contentType: MediaType.parse(mime),
        ),
      ],
    );
    return parseProducts(decoded);
  }

  static List<Product> parseProducts(dynamic decoded) {
    final map = JsonReaders.asMap(decoded);
    final raw = map == null
        ? decoded
        : (map['products'] ?? map['items'] ?? map['matches'] ?? decoded);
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

  static String? _mime(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    const types = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };
    return types[ext];
  }
}
