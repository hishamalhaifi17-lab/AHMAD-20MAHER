BEGIN;

CREATE TABLE IF NOT EXISTS public.acc_users (
    id TEXT PRIMARY KEY,
    auth_user_id UUID,
    email TEXT NOT NULL DEFAULT '',
    full_name TEXT NOT NULL DEFAULT '',
    phone TEXT NOT NULL DEFAULT '',
    username TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'employee',
    branch TEXT NOT NULL DEFAULT '',
    permissions JSONB NOT NULL DEFAULT '{}'::jsonb,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.acc_users
    ADD COLUMN IF NOT EXISTS auth_user_id UUID,
    ADD COLUMN IF NOT EXISTS email TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS full_name TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS phone TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS username TEXT,
    ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'employee',
    ADD COLUMN IF NOT EXISTS branch TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS permissions JSONB NOT NULL DEFAULT '{}'::jsonb,
    ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE public.acc_users DROP COLUMN IF EXISTS password;

UPDATE public.acc_users
SET username = COALESCE(
    NULLIF(LOWER(BTRIM(username)), ''),
    'user_' || SUBSTRING(MD5(id) FROM 1 FOR 12)
),
    email = COALESCE(LOWER(BTRIM(email)), ''),
    role = CASE WHEN LOWER(BTRIM(role)) = 'staff' THEN 'employee' ELSE LOWER(BTRIM(role)) END;

DO $$
DECLARE
    duplicate_usernames TEXT;
    duplicate_emails TEXT;
BEGIN
    SELECT STRING_AGG(names, '; ')
    INTO duplicate_usernames
    FROM (
        SELECT LOWER(BTRIM(username)) || ' [' || STRING_AGG(username, ', ') || ']' AS names
        FROM public.acc_users
        GROUP BY LOWER(BTRIM(username))
        HAVING COUNT(*) > 1
    ) AS duplicates;

    IF duplicate_usernames IS NOT NULL THEN
        RAISE EXCEPTION 'Duplicate usernames (case-insensitive) must be fixed before migration: %',
            duplicate_usernames;
    END IF;

    SELECT STRING_AGG(names, '; ')
    INTO duplicate_emails
    FROM (
        SELECT LOWER(BTRIM(email)) || ' [' || STRING_AGG(email, ', ') || ']' AS names
        FROM public.acc_users
        WHERE BTRIM(email) <> ''
        GROUP BY LOWER(BTRIM(email))
        HAVING COUNT(*) > 1
    ) AS duplicates;

    IF duplicate_emails IS NOT NULL THEN
        RAISE EXCEPTION 'Duplicate non-empty emails must be fixed before migration: %',
            duplicate_emails;
    END IF;
END;
$$;

UPDATE public.acc_users
SET username = LOWER(BTRIM(username)),
    email = LOWER(BTRIM(email));

ALTER TABLE public.acc_users
    ALTER COLUMN username SET NOT NULL,
    ALTER COLUMN email SET DEFAULT '',
    ALTER COLUMN email SET NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'public.acc_users'::regclass
          AND contype = 'f'
          AND conkey = ARRAY[
              (SELECT attnum
               FROM pg_attribute
               WHERE attrelid = 'public.acc_users'::regclass
                 AND attname = 'auth_user_id')
          ]::SMALLINT[]
    ) THEN
        ALTER TABLE public.acc_users
            ADD CONSTRAINT acc_users_auth_user_id_fkey
            FOREIGN KEY (auth_user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
    END IF;
END;
$$;

CREATE UNIQUE INDEX IF NOT EXISTS acc_users_username_ci_key
    ON public.acc_users (LOWER(username));
CREATE UNIQUE INDEX IF NOT EXISTS acc_users_auth_user_id_key
    ON public.acc_users (auth_user_id)
    WHERE auth_user_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS acc_users_email_key
    ON public.acc_users (LOWER(email))
    WHERE BTRIM(email) <> '';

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

ALTER TABLE public.acc_users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "allow_all_acc_users" ON public.acc_users;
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

COMMIT;
