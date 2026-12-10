import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseService {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  // ── Instance API (singleton pattern — used by Batch 7-13 services) ─────────

  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get firestore => FirebaseFirestore.instance;
  FirebaseMessaging get messaging => FirebaseMessaging.instance;

  User? get currentUser => Firebase.apps.isEmpty ? null : auth.currentUser;
  String? get currentUserId => currentUser?.uid;
  bool get isLoggedIn => currentUser != null;

  Stream<User?> authStateChanges() => Firebase.apps.isEmpty
      ? const Stream<User?>.empty()
      : auth.authStateChanges();

  CollectionReference<Map<String, dynamic>> collection(String path) =>
      firestore.collection(path);

  DocumentReference<Map<String, dynamic>> document(String path) =>
      firestore.doc(path);

  Future<String?> getDeviceToken() async {
    try {
      return await messaging.getToken();
    } catch (_) {
      return null;
    }
  }

  // ── Static API (backward compat for 278f377 committed code) ────────────────

  static final FirebaseFirestore db = FirebaseFirestore.instance;

  static String? get userId => instance.currentUserId;

  static CollectionReference<Map<String, dynamic>> products() =>
      db.collection('products');

  static CollectionReference<Map<String, dynamic>> users() =>
      db.collection('users');

  static CollectionReference<Map<String, dynamic>> alerts() =>
      db.collection('alerts');

  static CollectionReference<Map<String, dynamic>> analytics() =>
      db.collection('analytics');
}
