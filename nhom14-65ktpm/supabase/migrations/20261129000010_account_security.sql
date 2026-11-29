BEGIN;

-- 1. Kiem tra tai khoan da hoan thanh doi mat khau
CREATE FUNCTION public.has_completed_password_change()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.must_change_password = FALSE
    );
$$;

REVOKE ALL ON FUNCTION
    public.has_completed_password_change()
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.has_completed_password_change()
TO authenticated;

-- 2. Bao ve 6 bang nghiep vu
DO $$
DECLARE
    v_table TEXT;
BEGIN
    FOREACH v_table IN ARRAY ARRAY[
        'fields',
        'projects',
        'favorites',
        'personal_topics',
        'plans',
        'tasks'
    ]
    LOOP
        EXECUTE format(
            'CREATE POLICY password_change_required
             ON public.%I
             AS RESTRICTIVE
             FOR ALL
             TO authenticated
             USING (
                 (SELECT public.has_completed_password_change())
             )
             WITH CHECK (
                 (SELECT public.has_completed_password_change())
             )',
            v_table
        );
    END LOOP;
END;
$$;

-- 3. Bao ve cac RPC quan ly kho do an
CREATE OR REPLACE FUNCTION public.can_manage_projects()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
    SELECT COALESCE(
        public.get_my_role() = 'admin'
        AND public.has_completed_password_change(),
        FALSE
    );
$$;

-- 4. Bao ve quyen cap nhat ho so
REVOKE UPDATE ON public.profiles
FROM PUBLIC, anon, authenticated;

REVOKE UPDATE (
    full_name,
    student_code,
    class_name,
    role,
    must_change_password
)
ON public.profiles
FROM PUBLIC, anon, authenticated;

DROP POLICY IF EXISTS profiles_update_own
ON public.profiles;

-- 5. Khong cho client tu cap quyen
REVOKE EXECUTE ON FUNCTION
    public.set_user_role(UUID, TEXT)
FROM PUBLIC, anon, authenticated;

COMMIT;