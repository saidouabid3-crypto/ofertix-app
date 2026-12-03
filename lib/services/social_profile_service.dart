import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile_model.dart';
import 'auth_service.dart';
import 'profile_service.dart';

class SocialProfileService {
  SocialProfileService._();

  static final SocialProfileService instance = SocialProfileService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final AuthService _auth = AuthService.instance;

  CollectionReference<Map<String, dynamic>> get _follows =>
      _db.collection('user_follows');

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection('conversations');

  CollectionReference<Map<String, dynamic>> get _messages =>
      _db.collection('messages');

  String? get currentUserId => _auth.currentUserId;

  Future<UserProfileModel?> getProfileById(String uid) {
    return ProfileService.instance.getPublicProfileById(uid);
  }

  Future<bool> isFollowing(String creatorId) async {
    final followerId = currentUserId;

    if (followerId == null || creatorId.trim().isEmpty) return false;
    if (followerId == creatorId) return false;

    final followId = _followDocId(followerId: followerId, creatorId: creatorId);

    final doc = await _follows.doc(followId).get();

    return doc.exists;
  }

  Future<bool> toggleFollow(String creatorId) async {
    final followerId = currentUserId;

    if (followerId == null) {
      throw Exception('Debes iniciar sesión para seguir perfiles.');
    }

    if (followerId == creatorId) {
      throw Exception('No puedes seguir tu propio perfil.');
    }

    final already = await isFollowing(creatorId);
    return ProfileService.instance.setFollowing(creatorId, follow: !already);
  }

  Future<String> openConversation({
    required String creatorId,
    required String reelId,
    required String reelTitle,
  }) async {
    final buyerId = currentUserId;

    if (buyerId == null) {
      throw Exception('Debes iniciar sesión para enviar mensajes.');
    }

    if (buyerId == creatorId) {
      throw Exception('Este reel es tuyo.');
    }

    final cleanReelId = reelId.trim();
    if (cleanReelId.isEmpty || cleanReelId.length > 200) {
      throw Exception('Este reel no se puede usar para el chat.');
    }
    final title = reelTitle.trim().length > 200
        ? reelTitle.trim().substring(0, 200)
        : reelTitle.trim();
    final conversationId = _conversationDocId(
      buyerId: buyerId,
      creatorId: creatorId,
      reelId: cleanReelId,
    );

    final ref = _conversations.doc(conversationId);
    final snap = await ref.get();

    if (!snap.exists) {
      await ref.set({
        'id': conversationId,
        'buyer_id': buyerId,
        'creator_id': creatorId,
        'reel_id': cleanReelId,
        'reel_title': title,
        'last_message': '',
        'last_message_at': FieldValue.serverTimestamp(),
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'participants': [buyerId, creatorId],
      });
    }

    return conversationId;
  }

  Future<void> sendMessage({
    required String conversationId,
    required String receiverId,
    required String text,
  }) async {
    final senderId = currentUserId;

    if (senderId == null) {
      throw Exception('Debes iniciar sesión para enviar mensajes.');
    }

    final cleanText = text.trim().length > 2000
        ? text.trim().substring(0, 2000)
        : text.trim();

    if (cleanText.isEmpty) return;
    if (receiverId.trim().isEmpty || receiverId.trim() == senderId) return;

    final messageRef = _messages.doc();

    await _db.runTransaction((transaction) async {
      transaction.set(messageRef, {
        'id': messageRef.id,
        'conversation_id': conversationId,
        'sender_id': senderId,
        'receiver_id': receiverId.trim(),
        'text': cleanText,
        'type': 'text',
        'read': false,
        'created_at': FieldValue.serverTimestamp(),
      });

      transaction.update(_conversations.doc(conversationId), {
        'last_message': cleanText,
        'last_message_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(
    String conversationId,
  ) {
    return _messages
        .where('conversation_id', isEqualTo: conversationId)
        .orderBy('created_at', descending: true)
        .limit(80)
        .snapshots();
  }

  String _followDocId({required String followerId, required String creatorId}) {
    return '${followerId}_$creatorId';
  }

  String _conversationDocId({
    required String buyerId,
    required String creatorId,
    required String reelId,
  }) {
    return '${buyerId}_${creatorId}_$reelId';
  }
}
