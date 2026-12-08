# موجود (Mawjod) 📍

تطبيق المفقودات لطلاب جامعة الملك فهد للبترول والمعادن (KFUPM) — **Flutter + Firebase**.
يُمكّن الطالب من الإبلاغ عن غرض مفقود (صورة + صنف + موقع)، تصفّح المفقودات، والتواصل مع الناشر مباشرة (اتصال / واتساب).

---

## 🎯 المشكلة والحل
الطلاب يفقدون أغراضهم في مباني الجامعة، والقنوات الحالية (مجموعة تليجرام) غير منظّمة وغير فعّالة. «موجود» يجمع بلاغات المفقودات في مكان واحد منظّم وقابل للتصفية مع تخزين سحابي لحظي، ويربط من فقد غرضاً بمن قد يجده.

## ✅ المميزات وحالتها (Final Status)
**أساسية (كلها مكتملة):**
- [x] تسجيل دخول / إنشاء حساب مقيّد بإيميل الجامعة `@kfupm.edu.sa` (Firebase Auth) + حفظ الجلسة.
- [x] إنشاء بلاغ: صورة حقيقية (كاميرا/معرض) + صنف + موقع + ملاحظات، مع تحقّق — يُحفظ في Firestore ويظهر فوراً.
- [x] قائمة المفقودات من Firestore مع تصفية حسب الصنف.
- [x] تفاصيل البلاغ + تواصل مباشر (اتصال `tel:` / واتساب `wa.me`).
- [x] بلاغاتي: توسيع، زر «وجدته» (الحالة → «تم العثور عليه»)، حذف.
- [x] تعديل الملف الشخصي (الاسم/الجوال) في Firestore.
- [x] خيار «لست متأكداً من المكان» (موقع تقريبي/غير محدّد).

**اختيارية:** الإشعارات (شاشة عرض — *غير مكتملة*: منطق المطابقة التلقائية لم يُنفّذ).

## ▶️ التشغيل (Setup / Run)
```bash
flutter pub get
flutter run        # Android / iOS / Chrome
```
> يتطلب إعداد Firebase مرة واحدة (أدناه). لا توجد أسرار (secrets) في المستودع؛ إعدادات Firebase للعميل معرّفات عامة، والأمان مفروض عبر قواعد Firestore/Storage.

### 🔥 إعداد Firebase (مرة واحدة)
```bash
dart pub global activate flutterfire_cli
npm install -g firebase-tools && firebase login
flutterfire configure        # ينشئ lib/firebase_options.dart الحقيقي
```
ثم من [console.firebase.google.com](https://console.firebase.google.com):
1. فعّل **Authentication → Email/Password**.
2. أنشئ **Cloud Firestore** (Production mode) وانشر قواعد `firestore.rules`.

> ملاحظة: لا نستخدم Firebase Storage (يتطلب خطة مدفوعة). تُخزَّن صور البلاغات **مضغوطة داخل مستند Firestore** لإبقاء التطبيق مجانياً وموثوقاً.

## 🧱 المعمارية والتقنيات
- **إدارة الحالة:** **Provider (ChangeNotifier)** عبر `AppState` للحالة المشتركة (المستخدم + البلاغات + الفلتر)؛ `setState` للحالة المحلية.
- **مصدر البيانات/التخزين:** **طبقة Repository** (`ReportRepository` / `AuthRepository` كواجهات abstract) مع تطبيق **Firebase**:
  - `FirestoreReportRepository` — قراءة/كتابة البلاغات في Cloud Firestore (الصورة مضغوطة ومخزّنة داخل المستند كـ data URI).
  - `FirebaseAuthRepository` — المصادقة + ملف المستخدم في Firestore.
  - الفصل بالواجهات يسمح بحقن مستودعات في الذاكرة في الاختبارات دون شبكة.

## 📦 المكتبات (Packages)
| المكتبة | الغرض |
|---|---|
| firebase_core / firebase_auth / cloud_firestore | التهيئة + المصادقة + قاعدة البيانات السحابية |
| provider | إدارة الحالة المشتركة |
| image_picker | التقاط/اختيار صورة البلاغ (كاميرا/معرض) |
| url_launcher | فتح الاتصال (`tel:`) وواتساب (`wa.me`) |
| google_fonts | الخط العربي (Cairo) |
| intl · uuid | تنسيق التواريخ · معرّفات فريدة |

## 🗂️ هيكل المشروع
```
lib/
 ├─ core/           constants · theme · ui_helpers
 ├─ models/         app_user · report
 ├─ repositories/   report_repository (Firestore) · auth_repository (Firebase Auth)
 ├─ state/          app_state (Provider)
 ├─ screens/        login · signup · root_nav · home_feed · create_report
 │                  report_details · my_reports · notifications · profile
 ├─ widgets/        report_card · state_views · kfupm_logo
 ├─ firebase_options.dart   # يُولَّد بـ flutterfire configure
 └─ main.dart       # Firebase.initializeApp + AuthGate
test/   app_state_test (7) · widget_test (1) · fakes
firestore.rules
```

## 🧪 الاختبار
```bash
flutter analyze    # No issues found
flutter test       # 8 اختبارات ناجحة
```
**الاختبار اليدوي للتدفّق الرئيسي:** سجّل دخول/أنشئ حساب → «إبلاغ» (جرّب ترك خانة فاضية للتحقّق، وأرفق صورة) → «نشر البلاغ» → تأكد ظهوره في القائمة وفي «بلاغاتي» → اضغط «وجدته» → أعد تشغيل التطبيق وتأكد بقاء البيانات (Firestore).

## ⚠️ حدود معروفة (Known Limitations)
- الإشعارات شاشة عرض فقط؛ منطق مطابقة الصنف وإرسال التنبيه التلقائي **غير مكتمل** (ميزة اختيارية).
- الكاميرا تعمل على الأجهزة الحقيقية؛ على الويب يُستخدم اختيار ملف من المعرض.

## 👥 المساهمات (Team)
| الاسم | الرقم | المساهمة |
|---|---|---|
| Omar Alyamani | 202249820 | المستودعات (Firestore/Auth/Storage)، الحالة، الاختبارات |
| Abdullah Alshahrani | 202173050 | إنشاء البلاغ (صورة حقيقية) + تفاصيل البلاغ (اتصال/واتساب) |
| Omar Aljughaiman | 202172810  | القائمة والتصفية + ثيم Material 3 RTL |
| Rakan Alseed | 202181250 | المصادقة/الحساب + بلاغاتي + الإشعارات + التوثيق |

## 📄 المصادر والإفصاح (Sources & AI Disclosure)
- Flutter/Dart docs · حزم pub.dev (مذكورة أعلاه، تراخيص BSD/MIT/Apache-2.0) · خط Cairo (OFL) · أيقونات Material (Flutter).
- **AI-Use Disclosure:** استُخدمت أدوات الذكاء الاصطناعي **فقط** للتعلّم والتصحيح واقتراحات صغيرة وصياغة التوثيق، وفق سياسة المقرر. لم يُقدَّم تطبيق كامل مولّد بالـ AI، وكل عضو يفهم ويستطيع شرح الكود الذي كتبه.
