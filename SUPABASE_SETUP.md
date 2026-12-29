# إعداد Supabase للنظام

1. أنشئ مشروع Supabase، ثم نفّذ `ahmed-maher-supabase-schema.sql` كاملًا من **SQL Editor**. إذا كان لديك المشروع القديم، خذ نسخة احتياطية أولًا؛ السكربت يحذف عمود كلمات المرور النصية القديمة عمدًا. لإصلاح قاعدة موجودة دون إعادة تشغيل المخطط الكامل، خذ نسخة احتياطية ثم نفّذ `supabase/migrations/20261229153000_repair_user_accounts.sql` مرة واحدة من SQL Editor. يزيل التحديث عمود كلمة المرور النصية القديمة، وينشئ فهرسًا يمنع أسماء المستخدمين المكررة حتى مع اختلاف حالة الأحرف، ويضمن ربط ملفات المستخدمين بـ Auth وسياسات RLS. إذا أوقف التنفيذ بسبب أسماء أو عناوين بريد مكررة، عالج القيم المتعارضة أولًا ثم أعد تشغيله.
2. من **Authentication → Users** أنشئ حساب المدير الأول بكلمة مرور جديدة. انسخ معرّف المستخدم (UUID).
3. اربط الحساب بملف المدير في SQL Editor:

   للمشروع القديم الذي يحتوي على المستخدم المحلي `ham`:

   ```sql
   UPDATE public.acc_users
   SET auth_user_id = 'AUTH-USER-UUID',
       email = 'admin@example.com',
       role = 'admin',
       is_active = TRUE
   WHERE username = 'ham';
   ```

   للمشروع الجديد:

   ```sql
   INSERT INTO public.acc_users
       (id, auth_user_id, email, full_name, username, role, is_active)
   VALUES
       ('AUTH-USER-UUID', 'AUTH-USER-UUID', 'admin@example.com',
        'مدير النظام', 'admin', 'admin', TRUE);
   ```

   استبدل القيم التجريبية ببيانات الحساب الحقيقية. يجب أن يكون البريد الإلكتروني مطابقًا لحساب Auth.
4. ثبّت Supabase CLI، اربط المشروع (`supabase link`) وانشر وظيفة إدارة الحسابات:

   ```sh
   supabase functions deploy manage-app-user
   ```

   تعتمد الوظيفة على أسرار المشروع الافتراضية `SUPABASE_URL` و`SUPABASE_ANON_KEY` و`SUPABASE_SERVICE_ROLE_KEY`. لا تضع مفتاح `service_role` في التطبيق أو المستودع.
5. عطّل التسجيل العام في إعدادات Auth؛ المدير وحده ينشئ حسابات الموظفين من شاشة المستخدمين. في التطبيق، تدخل الحسابات المنشأة من شاشة المستخدمين باسم المستخدم وكلمة المرور؛ تستمر الحسابات القديمة في قبول بريد Auth حتى تعديلها. كلمة المرور لا تحفظ في `acc_users`؛ Supabase Auth هو المسؤول عنها.
6. يتصل التطبيق تلقائيًا بمشروع Supabase باستخدام رابط المشروع ومفتاح `publishable` العام المضمّنين في `index.html`. لا تستخدم مفتاح `service_role` في المتصفح. وظيفة إدارة المستخدمين تنشئ بريد Auth داخليًا اعتمادًا على اسم المستخدم؛ هذا البريد ليس وسيلة لاستعادة كلمة المرور.

يمنع RLS الوصول المجهول، ويسمح بالبيانات للمستخدمين النشطين المرتبطين بـ Supabase Auth. سياسات التطبيق الحالية لا تفصل بيانات المعاملات بين الموظفين؛ لا تمنح حسابات Auth إلا لمستخدمين موثوقين.

## تثبيت تطبيق Windows

نزّل ملف التثبيت من **Actions → Build Windows desktop installer → أحدث تشغيل ناجح → Artifacts → Ahmad-Maher-Accounting-Windows-Installer** في GitHub، ثم فك ضغط الأداة ونفّذ ملف Setup. يتطلب التطبيق اتصالًا بالإنترنت للوصول إلى Supabase ومكتبات الواجهة الخارجية. بيانات التطبيق المحلية محفوظة في ملف تعريف مستخدم Windows.

## تثبيت تطبيق Android

يتطلب بناء ملف APK تشغيل **Actions → Build Android APK → Run workflow** في GitHub. بعد اكتمال التشغيل، نزّل `Ahmad-Maher-Accounting-Android-APK` من صفحة الإصدار `v1.0.0` أو من قسم Artifacts في التشغيل. ثبّت APK على الهاتف، واسمح بالتثبيت من هذا المصدر إذا طلب Android ذلك. يتطلب التطبيق اتصالًا بالإنترنت؛ وملف APK الحالي موقّع بمفتاح debug للبناء.
