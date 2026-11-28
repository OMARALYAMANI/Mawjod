import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../models/app_user.dart';

/// واجهة مستودع المصادقة — تفصل التطبيق عن مزوّد الهوية.
abstract class AuthRepository {
  Future<AppUser?> currentUser();
  Future<AppUser> signIn({required String email, required String password});
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  });
  Future<AppUser> updateProfile({required String name, required String phone});
  Future<void> signOut();
}

/// تطبيق Firebase Authentication + Firestore (ملف المستخدم) — المصدر النهائي.
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  Future<AppUser> _profile(User user) async {
    final snap = await _userDoc(user.uid).get();
    final data = snap.data() ?? <String, dynamic>{};
    return AppUser(
      uid: user.uid,
      name: (data['name'] ?? user.displayName ?? '') as String,
      email: user.email ?? (data['email'] ?? '') as String,
      phone: (data['phone'] ?? '') as String,
    );
  }

  void _requireUniversityEmail(String email) {
    if (!email.trim().toLowerCase().endsWith('@$kUniversityEmailDomain')) {
      throw Exception('يجب استخدام إيميل الجامعة (@$kUniversityEmailDomain)');
    }
  }

  @override
  Future<AppUser?> currentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _profile(user);
  }

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    _requireUniversityEmail(email);
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      return await _profile(cred.user!);
    } on FirebaseAuthException catch (e) {
      throw Exception(_authMessage(e));
    }
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _requireUniversityEmail(email);
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final uid = cred.user!.uid;
      await _userDoc(uid).set({
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
      });
      await cred.user!.updateDisplayName(name.trim());
      return AppUser(
          uid: uid, name: name.trim(), email: email.trim(), phone: phone.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_authMessage(e));
    }
  }

  @override
  Future<AppUser> updateProfile(
      {required String name, required String phone}) async {
    final user = _auth.currentUser!;
    await _userDoc(user.uid)
        .set({'name': name.trim(), 'phone': phone.trim()}, SetOptions(merge: true));
    await user.updateDisplayName(name.trim());
    return _profile(user);
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'لا يوجد حساب بهذا الإيميل — أنشئ حساباً جديداً';
      case 'wrong-password':
      case 'invalid-credential':
        return 'الإيميل أو كلمة المرور غير صحيحة';
      case 'email-already-in-use':
        return 'هذا الإيميل مسجّل مسبقاً';
      case 'weak-password':
        return 'كلمة المرور ضعيفة (6 أحرف على الأقل)';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت — حاول مجدداً';
      default:
        return 'تعذّر إتمام العملية. حاول مرة أخرى.';
    }
  }
}
