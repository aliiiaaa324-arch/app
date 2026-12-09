# app

تطبيق آيفون بسيط (SwiftUI) يُبنى على GitHub Actions بدون ماك.

## طريقة البناء
1. ادخل تبويب **Actions**.
2. اختر **Build IPA**. البناء يشتغل تلقائياً مع كل تعديل، أو من زر **Run workflow**.
3. لما يخلص، نزّل `App-unsigned-ipa` من قسم **Artifacts**.

## الملفات
- `App/ContentView.swift`: شاشة التطبيق، وهنا تعدّل الشكل والمحتوى.
- `App/MyApp.swift`: نقطة بداية التطبيق.
- `project.yml`: إعدادات المشروع (XcodeGen يسوي منه مشروع Xcode وقت البناء).
- `.github/workflows/build.yml`: خطوات البناء على ماك GitHub.

## ملاحظة
الملف الناتج **غير موقّع**. لتثبيته على الآيفون تحتاج توقيع بحساب Apple
(مثلاً حساب Apple Developer ورفعه على TestFlight).
