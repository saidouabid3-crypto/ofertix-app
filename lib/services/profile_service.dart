import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/user_profile_model.dart';
import '../models/user_identity.dart';
import '../models/marketplace_item.dart';
import '../models/marketplace_review.dart';
import '../models/smart_reel_model.dart';
import '../core/config/api_endpoints.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'settings_service.dart';

class ProfileService {
  ProfileService._();

  static final ProfileService instance = ProfileService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final AuthService _auth = AuthService.instance;
  final SettingsService _settings = SettingsService.instance;
  final ApiService _api = ApiService.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  Future<UserProfileModel?> getCurrentProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _users.doc(user.uid).get();

    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      return UserProfileModel.fromMap({
        ...data,
        'uid': data['uid'] ?? user.uid,
        'email': data['email'] ?? user.email ?? '',
      });
    }

    return createProfileIfMissing();
  }

  Future<UserProfileModel?> createProfileIfMissing() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final ref = _users.doc(user.uid);
    final doc = await ref.get();

    if (doc.exists && doc.data() != null) {
      return UserProfileModel.fromMap(doc.data()!);
    }

    final country = await _settings.getCountry();
    final currency = await _settings.getCurrency();

    final baseProfile =
        UserProfileModel.empty(
          uid: user.uid,
          email: user.email ?? '',
          country: country,
          currency: currency,
        ).copyWith(
          displayName: user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : null,
          photoUrl: user.photoURL ?? '',
        );

    final uniqueUsername = await generateUniqueUsername(baseProfile.username);

    final display = _clip(baseProfile.displayName.trim(), 60);
    final profile = baseProfile.copyWith(
      displayName: display.length < 2 ? 'User' : display,
      username: uniqueUsername,
      usernameLower: uniqueUsername.toLowerCase(),
      email: _clip(baseProfile.email.trim(), 320),
      photoUrl: _clip(baseProfile.photoUrl.trim(), 2048),
      bio: _clip(baseProfile.bio.trim(), 140),
      country: _clip(baseProfile.country.trim(), 40),
      city: _clip(baseProfile.city.trim(), 80),
      currency: _clip(baseProfile.currency.trim().toUpperCase(), 8),
    );

    await ref.set(profile.toMap(), SetOptions(merge: true));

    return profile;
  }

  Future<UserProfileModel> updateProfile({
    required UserProfileModel profile,
    required String displayName,
    required String username,
    required String bio,
    required String country,
    String? city,
    required String currency,
    required bool isCreator,
    String? photoUrl,
  }) async {
    final cleanDisplayName = _clip(displayName.trim(), 60);
    final cleanUsername = sanitizeUsername(username);
    final cleanBio = _clip(bio.trim(), 140);

    if (cleanDisplayName.length < 2) {
      throw Exception('El nombre debe tener al menos 2 caracteres.');
    }

    if (!isValidUsername(cleanUsername)) {
      throw Exception(
        'El username debe tener 3-24 caracteres: letras, números o _.',
      );
    }

    final available = await isUsernameAvailable(
      username: cleanUsername,
      currentUid: profile.uid,
    );

    if (!available) {
      throw Exception('Este username ya está en uso.');
    }

    final updated = profile.copyWith(
      displayName: cleanDisplayName,
      username: cleanUsername,
      usernameLower: cleanUsername.toLowerCase(),
      bio: cleanBio,
      country: _clip(country.trim().isEmpty ? 'global' : country.trim(), 40),
      city: _clip(city?.trim() ?? profile.city, 80),
      currency: _clip(
        currency.trim().isEmpty ? 'EUR' : currency.trim().toUpperCase(),
        8,
      ),
      isCreator: isCreator,
      photoUrl: photoUrl ?? profile.photoUrl,
      updatedAt: DateTime.now(),
    );

    await _users
        .doc(profile.uid)
        .set(updated.toUpdateMap(), SetOptions(merge: true));

    try {
      final token = await _auth.getIdToken();
      if (token != null && token.trim().isNotEmpty) {
        await _api.put(
          '${ApiEndpoints.profiles}/me',
          body: {
            'display_name': updated.displayName,
            'username': updated.username,
            'bio': updated.bio,
            'country': updated.country,
            'city': updated.city,
            'currency': updated.currency,
            'is_creator': updated.isCreator,
          },
          extraHeaders: {'Authorization': 'Bearer ${token.trim()}'},
          timeout: const Duration(seconds: 20),
        );
      }
    } catch (_) {}

    await _settings.setCountry(updated.country);
    await _settings.setCurrency(updated.currency);

    return updated;
  }

  Future<bool> isUsernameAvailable({
    required String username,
    required String currentUid,
  }) async {
    final clean = sanitizeUsername(username).toLowerCase();
    if (!isValidUsername(clean)) return false;
    // Other users' documents are not readable. A signed-in save is enough.
    return currentUid.trim().isNotEmpty || clean.isNotEmpty;
  }

  Future<String> generateUniqueUsername(String base) async {
    final cleanBase = sanitizeUsername(base).isEmpty
        ? 'ofertix_user'
        : sanitizeUsername(base);

    var candidate = cleanBase;
    var counter = 1;

    while (true) {
      final available = await isUsernameAvailable(
        username: candidate,
        currentUid: _auth.currentUserId ?? '',
      );

      if (available) return candidate;

      counter++;
      candidate = '$cleanBase$counter';

      if (candidate.length > 24) {
        candidate =
            '${cleanBase.substring(0, cleanBase.length > 18 ? 18 : cleanBase.length)}$counter';
      }
    }
  }

  Future<UserProfileModel?> getProfileById(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return null;
    if (cleanUid == _auth.currentUserId) {
      final doc = await _users.doc(cleanUid).get();
      if (!doc.exists || doc.data() == null) return null;
      final data = doc.data()!;
      return UserProfileModel.fromMap({
        ...data,
        'uid': data['uid'] ?? cleanUid,
        'email': data['email'] ?? '',
      });
    }
    return getPublicProfileById(cleanUid);
  }

  Future<UserProfileModel?> getPublicProfileById(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return null;

    final decoded = await _api.get('${ApiEndpoints.profiles}/$cleanUid/public');
    if (decoded is Map) {
      return UserProfileModel.fromPublicMap(Map<String, dynamic>.from(decoded));
    }
    return null;
  }

  Future<UserIdentity?> getPublicIdentity(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return null;

    try {
      final decoded = await _api.get(
        '${ApiEndpoints.profiles}/$cleanUid/public',
      );
      if (decoded is Map) {
        return UserIdentity.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}

    return null;
  }

  Future<List<MarketplaceItem>> getSellItems({
    required String sellerId,
    int limit = 24,
  }) async {
    final cleanSellerId = sellerId.trim();
    if (cleanSellerId.isEmpty) return [];

    final decoded = await _getMaybeAuth(
      ApiEndpoints.profileSellItems(cleanSellerId),
      queryParameters: {'limit': limit.clamp(1, 50)},
    );
    final rawItems = decoded is Map ? decoded['items'] : decoded;
    if (rawItems is! List) return [];
    return rawItems
        .whereType<Map>()
        .map(
          (item) => MarketplaceItem.fromMap(
            Map<String, dynamic>.from(item),
            item['id']?.toString() ?? '',
          ),
        )
        .toList();
  }

  Future<MarketplaceReviewSummary> getProfileReviews(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return MarketplaceReviewSummary.empty;
    try {
      final decoded = await _api.get(ApiEndpoints.profileReviews(cleanUid));
      if (decoded is Map) {
        return MarketplaceReviewSummary.fromMap(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (_) {}
    return MarketplaceReviewSummary.empty;
  }

  Future<bool> followProfile(String uid) {
    return setFollowing(uid, follow: true);
  }

  Future<bool> setFollowing(String uid, {required bool follow}) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) {
      throw Exception('Perfil no válido.');
    }
    await _auth.ensureIdToken();
    final path = ApiEndpoints.profileFollow(cleanUid);
    final decoded = follow
        ? await _api.post(
            path,
            authorized: true,
            timeout: const Duration(seconds: 20),
          )
        : await _api.delete(
            path,
            authorized: true,
            timeout: const Duration(seconds: 20),
          );
    if (decoded is Map && decoded.containsKey('is_following')) {
      return decoded['is_following'] == true;
    }
    return follow;
  }

  Future<List<SmartReelModel>> getCreatorReels({
    required String creatorId,
    int limit = 24,
  }) async {
    final cleanCreatorId = creatorId.trim();
    if (cleanCreatorId.isEmpty) return [];

    final decoded = await _getMaybeAuth(
      ApiEndpoints.profileReels(cleanCreatorId),
      queryParameters: {'limit': limit.clamp(1, 50)},
    );
    final raw = decoded is List
        ? decoded
        : (decoded is Map ? decoded['items'] ?? decoded['reels'] : null);
    if (raw is! List) return [];

    final reels = raw
        .whereType<Map>()
        .map((item) => SmartReelModel.fromJson(Map<String, dynamic>.from(item)))
        .where((reel) => reel.bestVideoUrl.isNotEmpty)
        .toList();

    reels.sort((a, b) {
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return reels;
  }

  Future<bool> isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final token = await user.getIdTokenResult(true);
    final claims = token.claims ?? const <String, dynamic>{};
    if (claims['admin'] == true || claims['role'] == 'admin') {
      return true;
    }

    final doc = await _users.doc(user.uid).get();
    final data = doc.data();
    if (data == null) return false;

    final role = data['role']?.toString().toLowerCase().trim() ?? '';
    return data['isAdmin'] == true ||
        data['admin'] == true ||
        role == 'admin' ||
        role == 'owner';
  }

  Future<String> uploadAvatar(XFile file) async {
    final token = await _auth.getIdToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Not authenticated');
    }
    final bytes = await file.readAsBytes();
    final ext = file.name.split('.').last.toLowerCase();
    final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
    final result = await _api.postMultipart(
      ApiEndpoints.profileAvatar,
      files: [
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name,
          contentType: http.MediaType.parse(mime),
        ),
      ],
      extraHeaders: {'Authorization': 'Bearer ${token.trim()}'},
      timeout: const Duration(seconds: 60),
    );
    if (result is Map) {
      final url =
          result['photo_url']?.toString() ??
          result['secure_url']?.toString() ??
          '';
      if (url.isNotEmpty) return url;
    }
    throw Exception('Avatar upload failed');
  }

  static final RegExp usernamePattern = RegExp(r'^[a-z0-9_]{3,24}$');

  static bool isValidUsername(String value) => usernamePattern.hasMatch(value);

  static String _clip(String value, int max) {
    if (value.length <= max) return value;
    return value.substring(0, max);
  }

  Future<dynamic> _getMaybeAuth(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    if (_auth.currentUserId != null) {
      try {
        await _auth.ensureIdToken();
        return await _api.get(
          path,
          queryParameters: queryParameters,
          authorized: true,
        );
      } catch (_) {}
    }
    return _api.get(path, queryParameters: queryParameters);
  }

  String sanitizeUsername(String value) {
    final cleaned = value
        .trim()
        .toLowerCase()
        .replaceAll('@', '')
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    if (cleaned.length > 24) return cleaned.substring(0, 24);
    return cleaned;
  }
}
