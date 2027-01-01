# تطبيق ولي الأمر (Flutter)

أندرويد والمتصفح من شيفرة واحدة. الدخول برقم الجوال ورمز OTP، والعربية من اليمين والإنجليزية من اليسار
بالتبديل من التطبيق دون إعادة تشغيل.

- **عميلا الواجهتين** مولّدان من عقد OpenAPI في `packages/api-dart` (`scripts/codegen.sh`)، ولا طلب مكتوب باليد.
- **الترجمة والألوان** من `packages/i18n` و`packages/design-tokens` بالمولّد نفسه إلى `lib/l10n/*.arb`
  و`lib/theme/tokens.dart`؛ لا تُعدَّل هذه الملفات مباشرة.
- **الخط** IBM Plex Sans Arabic بترخيص OFL (`assets/fonts/OFL.txt`)، محوّل دون فقد من ملفات WOFF في حزمة IBM الرسمية
  `@ibm/plex-sans-arabic` 1.1.0 إلى TTF لأن Flutter لا يقرأ WOFF.
- **الجلسة**: رمز الوصول في الذاكرة، ورمز التجديد (90 يومًا) في التخزين الآمن للجهاز، ويُجدَّد قبل انتهاء الوصول بدقيقة.

## التشغيل

```bash
flutter pub get
flutter test
flutter run -d chrome --web-port 5174   # يحتاج المنظومة: docker compose up، ثم عنوان الخادم من الإعدادات
```

في `docker compose up` تخدم نسخة المتصفح على http://localhost:8083 مع تمرير `/api` إلى الخدمتين.

## نسخة APK للتجربة

يبنيها التكامل المستمر (مهمة `mobile`) ويرفعها ملفًا مرفقًا باسم `guardian-apk`. تسمح وحدها بـ HTTP بلا تشفير
(`ORG_GRADLE_PROJECT_eduCleartext=true`) لتصل خادمًا محليًا؛ عنوان الخادم يُضبط من زر الخادم في شاشة الدخول،
مثل `http://192.168.1.10:8080` لجهاز في الشبكة نفسها التي تعمل عليها المنظومة. توقيعها توقيع التطوير، فهي للتجربة فقط.

## الإشعارات الفورية

Firebase Cloud Messaging على أندرويد. تعمل حين يوجد `android/app/google-services.json` وقت البناء (في التكامل المستمر من سر المستودع
`GOOGLE_SERVICES_JSON`)، وبدونه يعمل التطبيق كاملًا بلا إشعارات فورية. الخطوات في `docs/runbooks/firebase-android-ar.md`.
