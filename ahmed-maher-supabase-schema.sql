-- ============================================================================
-- قاعدة البيانات الكاملة المتوافقة 100% مع نظام مكتب أحمد ماهر (v2.8 - v3.3)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.acc_users (
    id TEXT PRIMARY KEY,
    full_name TEXT NOT NULL,
    phone TEXT DEFAULT '',
    username TEXT NOT NULL UNIQUE,
    password TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'staff',
    branch TEXT DEFAULT '',
    permissions JSONB DEFAULT '{}'::jsonb,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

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


INSERT INTO public.acc_users (
    id, full_name, phone, username, password, role, branch, permissions, is_active
) VALUES (
    'usr_ham_local',
    'هشام ماهر (مدير النظام)',
    '',
    'ham',
    '1031999',
    'admin',
    'الرئيسي',
    '{"all": true}'::jsonb,
    TRUE
)
ON CONFLICT (username) DO UPDATE SET
    password = EXCLUDED.password,
    role = EXCLUDED.role,
    is_active = TRUE;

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
        EXECUTE format('CREATE POLICY "allow_all_%s" ON public.%I FOR ALL USING (true) WITH CHECK (true);', tbl, tbl);
    END LOOP;
END $$;