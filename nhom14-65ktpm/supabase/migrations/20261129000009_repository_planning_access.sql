BEGIN;

-- 1. Kiem tra ke hoach khong hop le
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM public.plans p
        JOIN public.personal_topics t
            ON t.id = p.personal_topic_id
        WHERE t.approval_status <> 'approved'
    ) THEN
        RAISE EXCEPTION 'Unapproved topics have plans';
    END IF;
END;
$$;

-- 2. Chi Admin quan ly kho do an
CREATE OR REPLACE FUNCTION public.can_manage_projects()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
    SELECT COALESCE(
        public.get_my_role() = 'admin',
        FALSE
    );
$$;

-- 3. Bo quyen sinh vien de xuat do an
DROP POLICY IF EXISTS projects_student_insert
ON public.projects;

REVOKE INSERT ON public.projects
FROM PUBLIC, anon, authenticated;

REVOKE INSERT (
    title, field_id, year, description,
    approach, technologies, submitted_by
)
ON public.projects
FROM PUBLIC, anon, authenticated;

-- 4. Tat ca vai tro duoc xem kho da cong bo
DROP POLICY IF EXISTS projects_select
ON public.projects;

CREATE POLICY projects_select
ON public.projects
FOR SELECT TO authenticated
USING (
    status = 'published'
    AND (SELECT public.get_my_role())
        IN ('student', 'lecturer', 'admin')
);

-- 5. Bo quyen quan ly linh vuc
REVOKE INSERT, UPDATE, DELETE
ON public.fields
FROM PUBLIC, anon, authenticated;

-- 6. RPC Admin them/sua do an lich su
CREATE FUNCTION public.save_historical_project(
    p_data JSONB,
    p_project_id UUID DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL
        OR NOT public.can_manage_projects()
    THEN
        RAISE EXCEPTION 'Access denied'
            USING ERRCODE = '42501';
    END IF;

    IF p_data IS NULL
        OR jsonb_typeof(p_data) <> 'object'
    THEN
        RAISE EXCEPTION 'Invalid project data';
    END IF;

    IF p_project_id IS NOT NULL
        AND NOT EXISTS (
            SELECT 1
            FROM public.projects
            WHERE id = p_project_id
              AND status = 'published'
        )
    THEN
        RAISE EXCEPTION 'Published project not found';
    END IF;

    RETURN public.save_repository_project(
        p_data || '{"status":"published"}'::jsonb,
        p_project_id
    );
END;
$$;

-- 7. RPC Admin xoa do an
CREATE FUNCTION public.delete_repository_project(
    p_project_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL
        OR NOT public.can_manage_projects()
    THEN
        RAISE EXCEPTION 'Access denied'
            USING ERRCODE = '42501';
    END IF;

    DELETE FROM public.projects
    WHERE id = p_project_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Project not found';
    END IF;
END;
$$;

-- 8. Bao ve RPC
REVOKE ALL ON FUNCTION
    public.save_historical_project(JSONB, UUID)
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION
    public.delete_repository_project(UUID)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.save_historical_project(JSONB, UUID)
TO authenticated;

GRANT EXECUTE ON FUNCTION
    public.delete_repository_project(UUID)
TO authenticated;

REVOKE EXECUTE ON FUNCTION
    public.review_project(UUID, TEXT)
FROM PUBLIC, anon, authenticated;

REVOKE EXECUTE ON FUNCTION
    public.save_repository_project(JSONB, UUID)
FROM PUBLIC, anon, authenticated;

-- 9. Chi lap ke hoach cho de tai da duyet
CREATE OR REPLACE FUNCTION public.owns_personal_topic(
    p_topic_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.personal_topics t
        WHERE t.id = p_topic_id
          AND t.user_id = auth.uid()
          AND t.approval_status = 'approved'
          AND public.get_my_role() = 'student'
    );
$$;

CREATE OR REPLACE FUNCTION public.owns_plan(
    p_plan_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.plans p
        WHERE p.id = p_plan_id
          AND public.owns_personal_topic(
              p.personal_topic_id
          )
    );
$$;

COMMIT;