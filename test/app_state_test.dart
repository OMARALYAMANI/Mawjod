// اختبارات منطق التطبيق (AppState) عبر مستودعات في الذاكرة — تثبت أن التدفّق
// يعمل من البداية للنهاية دون الحاجة إلى Firebase حقيقي.
import 'package:flutter_test/flutter_test.dart';
import 'package:mawjod/models/report.dart';
import 'package:mawjod/state/app_state.dart';

import 'fakes.dart';

void main() {
  test('تسجيل الدخول يحمّل البلاغات ويضبط المستخدم', () async {
    final state = AppState(
      auth: FakeAuthRepository(),
      reports: FakeReportRepository([sampleReport()]),
    );
    await state.signIn(email: 's202249820@kfupm.edu.sa', password: '123456');

    expect(state.isLoggedIn, isTrue);
    expect(state.feed.length, 1);
  });

  test('إيميل خارج نطاق الجامعة يُرفض', () async {
    final state =
        AppState(auth: FakeAuthRepository(), reports: FakeReportRepository());
    expect(
      () => state.signIn(email: 'omar@gmail.com', password: '123456'),
      throwsA(isA<Exception>()),
    );
  });

  test('إنشاء بلاغ يظهر فوراً في القائمة وبلاغاتي (تدفّق كامل)', () async {
    final state =
        AppState(auth: FakeAuthRepository(), reports: FakeReportRepository());
    await state.signIn(email: 's202249820@kfupm.edu.sa', password: '123456');
    expect(state.feed, isEmpty);

    await state.addReport(sampleReport(id: 'new1', ownerId: 'u1'));

    expect(state.feed.any((r) => r.id == 'new1'), isTrue);
    expect(state.myReports.any((r) => r.id == 'new1'), isTrue);
  });

  test('«وجدته» يحوّل الحالة لـ resolved ويزيله من القائمة الرئيسية', () async {
    final state = AppState(
      auth: FakeAuthRepository(),
      reports: FakeReportRepository([sampleReport(id: 'x1', ownerId: 'u1')]),
    );
    await state.signIn(email: 's202249820@kfupm.edu.sa', password: '123456');
    expect(state.feed.length, 1);

    await state.resolveReport('x1');

    expect(state.feed, isEmpty); // لم يعد مفقوداً مفتوحاً
    final mine = state.myReports.firstWhere((r) => r.id == 'x1');
    expect(mine.status, ReportStatus.resolved);
  });

  test('الفلتر حسب الصنف يحدّث القائمة', () async {
    final state = AppState(
      auth: FakeAuthRepository(),
      reports: FakeReportRepository([
        sampleReport(id: 'a', category: 'جوال'),
        sampleReport(id: 'b', category: 'مفاتيح'),
      ]),
    );
    await state.signIn(email: 's202249820@kfupm.edu.sa', password: '123456');
    expect(state.feed.length, 2);

    state.setCategoryFilter('جوال');
    expect(state.feed.length, 1);
    expect(state.feed.first.category, 'جوال');
  });

  test('حذف البلاغ يزيله من القائمة', () async {
    final state = AppState(
      auth: FakeAuthRepository(),
      reports: FakeReportRepository([sampleReport(id: 'del1')]),
    );
    await state.signIn(email: 's202249820@kfupm.edu.sa', password: '123456');
    await state.deleteReport('del1');
    expect(state.feed, isEmpty);
  });

  test('تحديث الملف الشخصي يغيّر المستخدم الحالي', () async {
    final state =
        AppState(auth: FakeAuthRepository(), reports: FakeReportRepository());
    await state.signIn(email: 's202249820@kfupm.edu.sa', password: '123456');
    await state.updateProfile(name: 'Omar Updated', phone: '0509998888');

    expect(state.currentUser!.name, 'Omar Updated');
    expect(state.currentUser!.phone, '0509998888');
  });
}
