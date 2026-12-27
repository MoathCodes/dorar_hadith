# Dorar Hadith Flutter

[English](README.md)

تهيئة Flutter لحزمة `dorar_hadith` مع مراجع مضمّنة يُتحقق منها وترقيات للقطات على المنصات الأصلية وذاكرة API دائمة وتهيئة أصول المتصفح.

## المحتويات

- [الإعداد](#الإعداد)
- [ألوان بطاقات الحديث](#ألوان-بطاقات-الحديث)
- [التخزين والتهيئة على المنصات الأصلية](#التخزين-والتهيئة-على-المنصات-الأصلية)
- [إعداد المتصفح](#إعداد-المتصفح)
- [التخزين المخصص](#التخزين-المخصص)
- [مفاتيح الأصول](#مفاتيح-الأصول)
- [الترقية](#الترقية)

## الإعداد

ثبّت الحزمة المساعدة. يتطلب الإصدار 0.8.0 لغة Dart بإصدار 3.13.0 وFlutter بإصدار 3.47.5 أو أحدث.

```sh
flutter pub add dorar_hadith_flutter
```

هيّئها قبل إنشاء عميل Dorar:

```dart
import 'package:dorar_hadith_flutter/dorar_hadith_flutter.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DorarHadithFlutter.ensureInitialized();
  runApp(const MyApp());
}
```

توفّر الحزمة الأساسية ملفات JSON وقاعدة البيانات وبيان المراجع تلقائيًا، ولا تحتاج إلى إعلانها في تطبيقك. تتحقق التهيئة من البيان وبصمات الملفات دون اتصال، ثم تتيح مصانع تحميل الأصول والاتصال بقواعد البيانات.

## ألوان بطاقات الحديث

استورد الحزمة الأساسية صراحةً؛ فالحزمة المساعدة لا تعيد تصدير واجهتها. استخدم لون حكم المصدر مع ألوان تطبيقك:

```dart
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/material.dart';

Color verdictColor(HadithBase hadith) => switch (hadith.verdictTone) {
  VerdictTone.positive => Colors.green,
  VerdictTone.negative => Colors.red,
  VerdictTone.unmarked => Colors.grey,
};
```

يتبع اللون إبراز الموقع، ولا يصنف درجة الحديث بدقة. اعرض `hadith.hukm` ونسبته إلى صاحبه مع اللون. تستخدم التنسيقات الغائبة أو غير المعروفة ونتائج API السريع وتبويب المتخصص غير المبرزة حاليًا وسجلات JSON القديمة التي لا تحتوي على لون القيمة `unmarked`. لا يُجرى طلب إضافي أو تخمين من ألفاظ الحكم.

يصف `Sharh.verdictTone` الحكم في رأس صفحة الشرح؛ وتحفظ الأحاديث المضمنة وبيانات المصادر ألوانها المستقلة. ويقرأ `Citation.verdictTone` قيمة `Verdict.tone`. وتُفك القيم المحفوظة غير المعروفة إلى `unmarked`. عند استبدال نص حكم المصدر يدويًا، أعد ضبط لونه أو وفر اللون المناسب معه. يُحلل اللون في الحزمة الأساسية دون الحاجة إلى تهيئة Flutter.

## التخزين والتهيئة على المنصات الأصلية

يُثبّت Flutter على المنصات الأصلية المراجع بصورة ذرية في مجلد دعم التطبيق، باسم خاص باللقطة بعد التحقق منها، ويفتحها للقراءة فقط. تستخدم ذاكرة استجابات API القابلة للكتابة ملف `cache.db` مستقلًا. وإذا تعذر على SQLite قراءة هذا الملف، يبقى في مكانه ويُستخدم `dorar_hadith_1_cache.db` بدلًا منه. تحافظ الترقية على ملف `rawi.db` القديم واللقطات السابقة والذاكرة المؤقتة والملفات المخصصة والتخزين غير المرتبط. وتبقى المفضلة وسجل التطبيق كما هما.

```dart
await DorarHadithFlutter.ensureInitialized(databaseDirectory: myDirectory);
```

تشترك الاستدعاءات المتزامنة بالإعداد نفسه في نتيجة مستقبلية واحدة. يمكن إعادة المحاولة بعد فشل التهيئة، وتبقى `isInitialized` بقيمة false. يرفع تغيير إعداد المجلد خطأ `DorarFlutterAdapterException`. تميّز أنواع الخطأ بين غياب الأصول واختلاف المخطط وفشل سلامة البيانات وفشل التثبيت وتعارض الإعداد، ويحتفظ `cause` بالخطأ الأصلي.

## إعداد المتصفح

يضبط مدخل المتصفح ملفات JSON المضمّنة وقواعد WebAssembly في الحزمة الأساسية. احذف `databaseDirectory` عند العمل على الويب. قدّم نسختين متوافقتين من `sqlite3.wasm` و`drift_worker.dart.js` عند عنوان التطبيق الأساسي. تشمل هوية تخزين المراجع إصدار اللقطة والمخطط والبصمة، وتبقى هوية ذاكرة API مستقلة.

يوضح [دليل المثال](example/README.md) إعداد العامل وWasm. حجبت سياسة CORS الطلبات المباشرة إلى موقع الدرر وواجهة API السريعة من مصدر المتصفح الذي اختُبر. للوصول عبر الشبكة، مرّر ناقلًا يستخدم خادم تطبيقك من خلال `DorarHttpClient(client: yourHttpClient)`. لا تتصل تهيئة الأصول دون شبكة بموقع الدرر.

## التخزين المخصص

يحافظ `createFlutterConnectionFactory` على ملكية أسماء الملفات المخصصة. مرّر `manifest` لتثبيت مُدار بعد التحقق، باسم يتضمن الإصدار. دون بيان، يدير المستدعي دورة حياة المراجع. لا تُستبدل الملفات المخصصة الموجودة، ويجب أن تستخدم المخطط 2. استخدم أداة `migrateReferenceDatabase` من الحزمة الأساسية لإنشاء نسخة مستقلة بالمخطط 2 والتحقق منها انطلاقًا من ملف بالمخطط 1.

يفتح `createFlutterCacheConnectionFactory` ذاكرة مؤقتة مستقلة قابلة للكتابة. يدعم `configureFlutterAssetLoader` تحميل JSON مخصصًا. ويتيح `installManagedReferenceSnapshot` تثبيتًا مُدارًا صريحًا على المنصات الأصلية. أدوات تثبيت الملفات الأصلية غير متاحة في المتصفح.

## مفاتيح الأصول

توفّر الحزمة الأساسية مفاتيح الأصول التالية:

- `packages/dorar_hadith/assets/data/book.json`
- `packages/dorar_hadith/assets/data/mohdith.json`
- `packages/dorar_hadith/assets/data/reference_manifest.json`
- `packages/dorar_hadith/assets/database/rawi.db`

يحافظ تحويل ByteData على الإزاحة والطول للجزء المُعاد، ولا تدخل البايتات الواقعة خارجه في محتوى قاعدة البيانات.

## الترقية

عند الترقية من 0.7.0، اقرأ [دليل الانتقال إلى 0.8.0](https://github.com/MoathCodes/dorar_hadith/blob/main/doc/MIGRATION_0_8_0.md). ويبقى استدعاء التهيئة كما هو.

وعند الترقية من 0.5.x، اقرأ أيضًا [دليل الانتقال إلى 0.6.0](https://github.com/MoathCodes/dorar_hadith/blob/main/doc/MIGRATION_0_6_0.md) لمعرفة عرض الشروح المنظّم ونسبة الكلام إلى المتحدث بعد المراجعة والمرشحات وترقيم الصفحات وصيغة الذاكرة المؤقتة 3 وتوافق JSON المحفوظ. ويعرض [دليل النشر](https://github.com/MoathCodes/dorar_hadith/blob/main/doc/RELEASE.md) فحوص النشر.
