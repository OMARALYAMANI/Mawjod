import 'package:mawjod/models/app_user.dart';
import 'package:mawjod/models/report.dart';
import 'package:mawjod/repositories/auth_repository.dart';
import 'package:mawjod/repositories/report_repository.dart';

/// مستودع بلاغات في الذاكرة للاختبارات (يحاكي سلوك Firestore دون شبكة).
class FakeReportRepository implements ReportRepository {
  final List<Report> store = [];

  FakeReportRepository([List<Report>? seed]) {
    if (seed != null) store.addAll(seed);
  }

  @override
  Future<List<Report>> fetchReports() async =>
      List.of(store)..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> add(Report r) async => store.insert(0, r);

  @override
  Future<void> update(Report r) async {
    final i = store.indexWhere((x) => x.id == r.id);
    if (i != -1) store[i] = r;
  }

  @override
  Future<void> delete(String id) async => store.removeWhere((x) => x.id == id);
}

/// مستودع مصادقة في الذاكرة للاختبارات.
class FakeAuthRepository implements AuthRepository {
  AppUser? current;

  bool _isUniversity(String email) =>
      email.trim().toLowerCase().endsWith('@kfupm.edu.sa');

  @override
  Future<AppUser?> currentUser() async => current;

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    if (!_isUniversity(email)) throw Exception('يجب استخدام إيميل الجامعة');
    return current = AppUser(
        uid: 'u1', name: 'Omar Alyamani', email: email, phone: '0544455667');
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (!_isUniversity(email)) throw Exception('يجب استخدام إيميل الجامعة');
    return current = AppUser(uid: 'u2', name: name, email: email, phone: phone);
  }

  @override
  Future<AppUser> updateProfile(
      {required String name, required String phone}) async {
    return current = AppUser(
        uid: current!.uid, name: name, email: current!.email, phone: phone);
  }

  @override
  Future<void> signOut() async => current = null;
}

/// بلاغ تجريبي للاختبارات.
Report sampleReport({
  String id = 'r1',
  ReportType type = ReportType.lost,
  ReportStatus status = ReportStatus.open,
  String category = 'جوال',
  String ownerId = 'u1',
}) =>
    Report(
      id: id,
      type: type,
      category: category,
      title: 'عنصر $id',
      building: 'المكتبة',
      notes: '',
      imageUrl: '',
      status: status,
      ownerId: ownerId,
      ownerName: 'Tester',
      ownerPhone: '0500000000',
      createdAt: DateTime.now(),
    );
