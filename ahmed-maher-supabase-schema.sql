-- ============================================================================
-- قاعدة البيانات الكاملة المتوافقة 100% مع نظام مكتب أحمد ماهر (v2.8 - v3.3)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.acc_users (
    id TEXT PRIMARY KEY,
    auth_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL DEFAULT '',
    full_name TEXT NOT NULL,
    phone TEXT DEFAULT '',
    username TEXT NOT NULL UNIQUE,
    role TEXT NOT NULL DEFAULT 'staff',
    branch TEXT DEFAULT '',
    permissions JSONB DEFAULT '{}'::jsonb,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.acc_users
    ADD COLUMN IF NOT EXISTS auth_user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    ADD COLUMN IF NOT EXISTS email TEXT NOT NULL DEFAULT '';
ALTER TABLE public.acc_users DROP COLUMN IF EXISTS password;
CREATE UNIQUE INDEX IF NOT EXISTS acc_users_auth_user_id_key
    ON public.acc_users (auth_user_id) WHERE auth_user_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS acc_users_username_ci_key
    ON public.acc_users (LOWER(username));
CREATE UNIQUE INDEX IF NOT EXISTS acc_users_email_key
    ON public.acc_users (lower(email)) WHERE email <> '';

CREATE TABLE IF NOT EXISTS public.acc_clients (
    id TEXT PRIMARY KEY,
    client_name TEXT NOT NULL,
    tax_number TEXT DEFAULT '',
    phone TEXT DEFAULT '',
    address TEXT DEFAULT '',
    branch TEXT DEFAULT '',
    currency TEXT DEFAULT 'YER',
    notes TEXT DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_custodies (
    id TEXT PRIMARY KEY,
    employee_id TEXT,
    employee_name TEXT DEFAULT '',
    declaration_number TEXT DEFAULT '',
    port_name TEXT DEFAULT '',
    amount NUMERIC(18, 2) NOT NULL DEFAULT 0,
    currency TEXT DEFAULT 'YER',
    exchange_rate NUMERIC(12, 4) DEFAULT 1,
    custody_date TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'open',
    notes TEXT DEFAULT '',
    created_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_custody_expenses (
    id TEXT PRIMARY KEY,
    custody_id TEXT NOT NULL,
    employee_id TEXT,
    expense_amount NUMERIC(18, 2) NOT NULL DEFAULT 0,
    expense_description TEXT NOT NULL,
    expense_date TEXT NOT NULL,
    attachment_data TEXT DEFAULT '',
    attachment_name TEXT DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_initial_declarations (
    id TEXT PRIMARY KEY,
    merchant_name TEXT NOT NULL,
    beneficiary TEXT NOT NULL,
    truck_number TEXT NOT NULL,
    item_type TEXT NOT NULL,
    customs_port TEXT DEFAULT '',
    customs_fees NUMERIC(18, 2) DEFAULT 0,
    driver_name TEXT DEFAULT '',
    driver_phone TEXT DEFAULT '',
    declaration_date TEXT DEFAULT '',
    status TEXT DEFAULT 'pending',
    notes TEXT DEFAULT '',
    created_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_final_declarations (
    id TEXT PRIMARY KEY,
    client_id TEXT NOT NULL,
    port_name TEXT NOT NULL,
    declaration_number TEXT NOT NULL,
    policy_no TEXT DEFAULT '',
    trucks_count INTEGER DEFAULT 1,
    declaration_date TEXT NOT NULL,
    total_declaration_fees NUMERIC(18, 2) DEFAULT 0,
    other_fees NUMERIC(18, 2) DEFAULT 0,
    clearance_fees NUMERIC(18, 2) DEFAULT 0,
    other_fees_items JSONB DEFAULT '[]'::jsonb,
    notes TEXT DEFAULT '',
    created_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_client_transactions (
    id TEXT PRIMARY KEY,
    client_id TEXT NOT NULL,
    final_declaration_id TEXT,
    transaction_type TEXT NOT NULL CHECK (transaction_type IN ('debit', 'credit')),
    amount NUMERIC(18, 2) NOT NULL DEFAULT 0,
    currency TEXT DEFAULT 'YER',
    exchange_rate NUMERIC(12, 4) DEFAULT 1,
    original_amount NUMERIC(18, 2) DEFAULT 0,
    declaration_number TEXT DEFAULT '',
    notes TEXT DEFAULT '',
    attachment_data TEXT DEFAULT '',
    attachment_name TEXT DEFAULT '',
    transaction_date TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_exchangers (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    exchanger_name TEXT DEFAULT '',
    phone TEXT DEFAULT '',
    branch TEXT DEFAULT '',
    currency TEXT DEFAULT 'YER',
    notes TEXT DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_exchanger_transactions (
    id TEXT PRIMARY KEY,
    exchanger_id TEXT NOT NULL,
    transaction_type TEXT NOT NULL CHECK (transaction_type IN ('debit', 'credit')),
    amount NUMERIC(18, 2) NOT NULL DEFAULT 0,
    raw_amount NUMERIC(18, 2) DEFAULT 0,
    currency TEXT DEFAULT 'YER',
    exchange_rate NUMERIC(12, 4) DEFAULT 1,
    ref_no TEXT DEFAULT '',
    notes TEXT DEFAULT '',
    tx_date TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_chart_of_accounts (
    id TEXT PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN ('asset', 'liability', 'equity', 'revenue', 'expense')),
    normal_side TEXT NOT NULL CHECK (normal_side IN ('debit', 'credit')),
    parent_id TEXT DEFAULT '',
    opening_balance NUMERIC(18, 2) DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_journal_entries (
    id TEXT PRIMARY KEY,
    entry_no TEXT NOT NULL,
    voucher_type TEXT DEFAULT 'jv',
    entry_date TEXT NOT NULL,
    linked_client_id TEXT DEFAULT '',
    linked_exchanger_id TEXT DEFAULT '',
    description TEXT NOT NULL,
    lines JSONB NOT NULL DEFAULT '[]'::jsonb,
    total_debit NUMERIC(18, 2) NOT NULL DEFAULT 0,
    total_credit NUMERIC(18, 2) NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'posted',
    created_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO public.acc_chart_of_accounts
    (id, code, name, category, normal_side, parent_id, opening_balance)
VALUES
    ('coa_1000', '1000', 'الأصول', 'asset', 'debit', '', 0),
    ('coa_1100', '1100', 'الأصول المتداولة', 'asset', 'debit', 'coa_1000', 0),
    ('coa_1101', '1101', 'الصندوق الرئيسي', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1102', '1102', 'البنوك والحسابات الجارية', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1103', '1103', 'حسابات العملاء والمدينين', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1104', '1104', 'حسابات الصرافين (لنا)', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1105', '1105', 'عهد الموظفين والمخلصين', 'asset', 'debit', 'coa_1100', 0),
    ('coa_2000', '2000', 'الخصوم والالتزامات', 'liability', 'credit', '', 0),
    ('coa_2100', '2100', 'الالتزامات المتداولة', 'liability', 'credit', 'coa_2000', 0),
    ('coa_2101', '2101', 'الموردون والجهات الدائنة', 'liability', 'credit', 'coa_2100', 0),
    ('coa_2102', '2102', 'حسابات الصرافين (عليهم)', 'liability', 'credit', 'coa_2100', 0),
    ('coa_2103', '2103', 'رسوم وأمانات جمركية مستحقة', 'liability', 'credit', 'coa_2100', 0),
    ('coa_3000', '3000', 'حقوق الملكية', 'equity', 'credit', '', 0),
    ('coa_3101', '3101', 'رأس المال', 'equity', 'credit', 'coa_3000', 0),
    ('coa_3102', '3102', 'الأرباح المحتجزة / فائض التشغيل', 'equity', 'credit', 'coa_3000', 0),
    ('coa_4000', '4000', 'الإيرادات التشغيلية', 'revenue', 'credit', '', 0),
    ('coa_4101', '4101', 'إيرادات أجور التخليص الجمركي', 'revenue', 'credit', 'coa_4000', 0),
    ('coa_4102', '4102', 'إيرادات خدمات ومتابعة البيانات', 'revenue', 'credit', 'coa_4000', 0),
    ('coa_4103', '4103', 'إيرادات أخرى متنوعة', 'revenue', 'credit', 'coa_4000', 0),
    ('coa_5000', '5000', 'المصروفات التشغيلية والإدارية', 'expense', 'debit', '', 0),
    ('coa_5101', '5101', 'رسوم بيانات وأرضيات جمركية مدفوعة', 'expense', 'debit', 'coa_5000', 0),
    ('coa_5102', '5102', 'مصروفات تشغيل القواطر والمنافذ', 'expense', 'debit', 'coa_5000', 0),
    ('coa_5103', '5103', 'الرواتب والأجور والحوافز', 'expense', 'debit', 'coa_5000', 0),
    ('coa_5104', '5104', 'إيجارات ومرافق ومصاريف إدارية', 'expense', 'debit', 'coa_5000', 0)
ON CONFLICT (id) DO UPDATE SET
    code = EXCLUDED.code,
    name = EXCLUDED.name,
    category = EXCLUDED.category,
    normal_side = EXCLUDED.normal_side,
    parent_id = EXCLUDED.parent_id;

CREATE TABLE IF NOT EXISTS public.acc_fiscal_periods (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    start_date TEXT NOT NULL,
    end_date TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
    closed_at TEXT DEFAULT '',
    notes TEXT DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.acc_ports (
    id TEXT PRIMARY KEY,
    port_code TEXT NOT NULL,
    port_name TEXT NOT NULL,
    region TEXT DEFAULT 'جمركي',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


CREATE OR REPLACE FUNCTION public.is_active_app_user()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.acc_users
        WHERE auth_user_id = (SELECT auth.uid())
          AND is_active = TRUE
    );
$$;

CREATE OR REPLACE FUNCTION public.is_app_admin()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.acc_users
        WHERE auth_user_id = (SELECT auth.uid())
          AND is_active = TRUE
          AND role = 'admin'
    );
$$;

REVOKE ALL ON FUNCTION public.is_active_app_user() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_app_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_active_app_user() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_app_admin() TO authenticated;

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOR tbl IN
        SELECT unnest(ARRAY[
            'acc_users', 'acc_clients', 'acc_custodies', 'acc_custody_expenses',
            'acc_initial_declarations', 'acc_final_declarations', 'acc_client_transactions',
            'acc_exchangers', 'acc_exchanger_transactions', 'acc_chart_of_accounts',
            'acc_journal_entries', 'acc_fiscal_periods', 'acc_ports'
        ])
    LOOP
        EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY;', tbl);
        EXECUTE format('DROP POLICY IF EXISTS "allow_all_%s" ON public.%I;', tbl, tbl);
        EXECUTE format('DROP POLICY IF EXISTS "authenticated_active_%s" ON public.%I;', tbl, tbl);
        IF tbl <> 'acc_users' THEN
            EXECUTE format(
                'CREATE POLICY "authenticated_active_%s" ON public.%I FOR ALL TO authenticated USING (public.is_active_app_user()) WITH CHECK (public.is_active_app_user());',
                tbl, tbl
            );
            EXECUTE format('REVOKE ALL ON public.%I FROM anon;', tbl);
            EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated;', tbl);
        END IF;
    END LOOP;
END $$;

DROP POLICY IF EXISTS "acc_users_read" ON public.acc_users;
CREATE POLICY "acc_users_read" ON public.acc_users
    FOR SELECT TO authenticated
    USING (auth_user_id = (SELECT auth.uid()) OR public.is_app_admin());
DROP POLICY IF EXISTS "acc_users_admin_manage" ON public.acc_users;
CREATE POLICY "acc_users_admin_manage" ON public.acc_users
    FOR ALL TO authenticated
    USING (public.is_app_admin())
    WITH CHECK (public.is_app_admin());
REVOKE ALL ON public.acc_users FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.acc_users TO authenticated;