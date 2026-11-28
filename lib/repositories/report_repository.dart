import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report.dart';

/// واجهة مستودع البلاغات — تفصل منطق التطبيق عن مصدر البيانات.
/// التطبيق النهائي يستخدم [FirestoreReportRepository]؛ الاختبارات تستخدم تطبيقاً
/// داخلياً في الذاكرة. هذا الفصل يسمح باستبدال المصدر دون تغيير الشاشات.
abstract class ReportRepository {
  Future<List<Report>> fetchReports();
  Future<void> add(Report report);
  Future<void> update(Report report);
  Future<void> delete(String id);
}

/// تطبيق Cloud Firestore (مصدر البيانات النهائي).
/// تُخزَّن صورة البلاغ مضغوطة داخل مستند البلاغ (data URI) بدل Firebase Storage،
/// لأن Storage يتطلب خطة مدفوعة — وهذا يبقي التطبيق مجانياً وموثوقاً.
class FirestoreReportRepository implements ReportRepository {
  final FirebaseFirestore _db;

  FirestoreReportRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('reports');

  @override
  Future<List<Report>> fetchReports() async {
    final snap = await _col.orderBy('createdAt', descending: true).get();
    return snap.docs.map((d) => Report.fromMap(d.id, d.data())).toList();
  }

  @override
  Future<void> add(Report report) async {
    await _col.doc(report.id).set(report.toMap());
  }

  @override
  Future<void> update(Report report) async {
    await _col.doc(report.id).set(report.toMap());
  }

  @override
  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}
