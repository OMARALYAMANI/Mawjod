// اختبار دخان: التطبيق يقلع (شاشة إقلاع) ثم يعرض شاشة الدخول (لا جلسة).
import 'package:flutter_test/flutter_test.dart';
import 'package:mawjod/main.dart';

import 'fakes.dart';

void main() {
  testWidgets('التطبيق يقلع ويعرض شاشة الدخول', (WidgetTester tester) async {
    await tester.pumpWidget(MawjodApp(
      authRepository: FakeAuthRepository(),
      reportRepository: FakeReportRepository(),
    ));

    // شاشة الإقلاع تعرض شعار الجامعة.
    expect(find.text('KFUPM'), findsOneWidget);

    // بعد انتهاء الإقلاع (لا جلسة) تظهر شاشة تسجيل الدخول.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('تسجيل الدخول'), findsWidgets);
  });
}
