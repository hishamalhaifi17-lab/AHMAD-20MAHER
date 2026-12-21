# إعداد Supabase للنظام

1. أنشئ مشروع Supabase، ثم نفّذ `ahmed-maher-supabase-schema.sql` كاملًا من **SQL Editor**. إذا كان لديك المشروع القديم، خذ نسخة احتياطية أولًا؛ السكربت يحذف عمود كلمات المرور النصية القديمة عمدًا.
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
5. عطّل التسجيل العام في إعدادات Auth؛ المدير وحده ينشئ حسابات الموظفين من شاشة المستخدمين. بعد تسجيل دخول المدير، اربط المستخدمين القدامى غير المرتبطين بإدخال بريدهم وكلمة مرور أولية جديدة في شاشة **المستخدمون**.
6. افتح التطبيق، أدخل رابط المشروع ومفتاح `anon`/`publishable` في بطاقة الاتصال، ثم اختبر الاتصال وسجّل الدخول ببريد Auth وكلمته. المفتاح العام يُحفظ محليًا في المتصفح؛ لا تستخدم مفتاح `service_role`.

يمنع RLS الوصول المجهول، ويسمح بالبيانات للمستخدمين النشطين المرتبطين بـ Supabase Auth. سياسات التطبيق الحالية لا تفصل بيانات المعاملات بين الموظفين؛ لا تمنح حسابات Auth إلا لمستخدمين موثوقين.
