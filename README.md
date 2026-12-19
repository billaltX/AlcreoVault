# AlcreoVault v2 — تطبيق أونلاين (ويب · أندرويد · Windows)

AlcreoVault هو تطبيق الكريوفولت لتسيير الأموال الشخصية، من Al Creoteco.
**Flutter + Supabase**: كود واحد يخدم في المتصفح، في الهاتف، وكبرنامج Windows.
كل واحد يدخل بالإيمايل وكلمة السر، ويشوف غير البيانات تاعو.

## كيفاش تخدم

```
Flutter (واجهة واحدة لكل الأجهزة)
   │  التبديل يتسجّل في الجهاز أولاً (يخدم حتى بلا أنترنت)
   │  ثم يتبعث لـ Supabase  ←→  Realtime يجيب تبديلات الأجهزة الأخرى
Supabase
   ├─ Auth (email + password)
   └─ PostgreSQL + RLS: كل سطر عندو user_id، وكل حساب يشوف غير سطورو
```

**الجداول:** `user_state` · `categories` · `transactions` · `goals` · `contributions` · `reminders`
(الملف `supabase/schema.sql`)

## 1) Supabase (مرة وحدة)

1. أنشئ مشروع في supabase.com (المجاني يكفي للبداية).
2. روح لـ **SQL Editor**، الصق محتوى `supabase/schema.sql`، وضغط **Run**.
   هذا يدير الجداول، والـRLS، والـRealtime، ودالة حذف الحساب.
3. في **Authentication → URL Configuration**، حط **Site URL** = رابط نسخة الويب
   (مثلاً `https://USER.github.io/alcreovault/`).
   رابط «نسيت كلمة السر» يبعث لهنا.
4. من **Project Settings → API**، خذ زوج الحوايج هذو:
   - `Project URL`
   - `anon public key`

   الـanon key عادي يكون داخل التطبيق، لخاطر الـRLS هو اللي يحمي البيانات.

## 2) على جهازك

```bash
copy env.example.json env.json     # وحط فيه SUPABASE_URL و SUPABASE_ANON_KEY
tool\setup.bat                     # Windows (مرة وحدة) — أو tool/setup.sh
flutter run -d chrome  --dart-define-from-file=env.json   # الويب
flutter run -d windows --dart-define-from-file=env.json   # برنامج Windows
flutter run            --dart-define-from-file=env.json   # الهاتف (USB)
```

## 3) GitHub يبني كلش وحدو

1. ارفع المشروع لـrepository، وتأكد بلي المجلد `.github` تزاد.
2. في **Settings → Secrets and variables → Actions**، زيد سرّين:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
3. في **Settings → Pages**، اختار **Source = GitHub Actions**.
4. مع كل push، الـworkflow يدير هذا:
   - **الويب:** analyze، ومن بعد tests، ومن بعد ينشره على **GitHub Pages**. هذا هو الرابط اللي تعطيه للناس.
   - **أندرويد:** `AlcreoVault-android` (APK) في Artifacts.
   - **Windows:** `AlcreoVault-windows.zip` في Artifacts. تفكّو وتشغّل `alcreovault.exe`.
   - **tag `v2.0.0`:** الـAPK والـzip يتحطو وحدهم في Releases.

## المزايا

- **الحسابات:** تسجيل، دخول، نسيت كلمة السر، تبديل كلمة السر، وحذف الحساب نهائياً.
- **الرئيسية:**
  - الشهر بأسهم التنقّل، والرصيد الافتتاحي (تلقائي ولا يدوي)، والدخل والمصاريف.
  - الميزانيات (تنبيه من 80%)، الأهداف، آخر المعاملات، وتوزيع المصاريف.
- **المعاملات:** دخل ولا مصروف، الفئة، المستفيد، التاريخ، التكرار كل شهر، والملاحظات. وكاين بحث في كل المعاملات.
- **الأهداف:** إيداع وسحب، مربوطين بالرصيد ولا لا، الموعد، الشهري اللازم، والتاريخ.
- **التقارير:** 6 أشهر، مقارنة بالشهر اللي فات، تحليل الفئات (دائرة)، نسبة الادخار، ونسخ التقرير.
- **أخرى:**
  - التذكيرات، وتسيير الفئات (ترتيب، إخفاء، تعديل، إضافة)، وبيانات تجريبية.
  - 3 لغات (RTL)، داكن وفاتح، 6 ألوان، PIN، والوضع الخاص.
- **في الكمبيوتر:** قائمة جانبية، والكروت على عمودين (وثلاثة في الشاشات الكبيرة)، واختصارات:
  - `N` معاملة جديدة
  - `/` بحث
  - `1` حتى `5` الأقسام

Touati Billal · Al Creoteco · alcreotico@gmail.com
