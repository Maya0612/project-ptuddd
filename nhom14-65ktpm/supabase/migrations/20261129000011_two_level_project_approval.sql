-- ============================================================
-- MIGRATION 11: TWO-LEVEL PROJECT PROPOSAL APPROVAL
-- Du an: PTUDDD - Nhom 14 - 65KTPM
-- Quy trinh: Sinh vien -> Giang vien (Cap 1) -> Admin (Cap 2)
-- ============================================================

BEGIN;

-- ============================================================
-- 1. MO RONG BANG PUBLIC.PROJECTS
-- ============================================================

ALTER TABLE public.projects
    ADD COLUMN IF NOT EXISTS supervisor_id UUID
        REFERENCES public.profiles(id)
        ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

CREATE INDEX IF NOT EXISTS idx_projects_supervisor_id
ON public.projects(supervisor_id);

-- Xoa constraint CHECK cu cua cot status (neu co) va cap nhat danh sach trang thai
DO $$
DECLARE
    v_constraint_name TEXT;
BEGIN
    FOR v_constraint_name IN
        SELECT c.conname
        FROM pg_constraint c
        JOIN pg_class t ON t.oid = c.conrelid
        JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = 'public'
          AND t.relname = 'projects'
          AND c.contype = 'c'
          AND pg_get_constraintdef(c.oid) ILIKE '%status%'
    LOOP
        EXECUTE format(
            'ALTER TABLE public.projects DROP CONSTRAINT %I',
            v_constraint_name
        );
    END LOOP;
END;
$$;

ALTER TABLE public.projects
    ADD CONSTRAINT projects_status_check CHECK (
        status IN (
            'pending',
            'published',
            'rejected',
            'pending_lecturer',
            'pending_admin',
            'approved',
            'rejected_lecturer',
            'rejected_admin'
        )
    );

-- Cap quyen SELECT cho cac cot moi bo sung va reviewed_by
GRANT SELECT (
    supervisor_id,
    rejection_reason,
    reviewed_by
)
ON public.projects
TO authenticated;

-- Cap nhat RLS SELECT tren public.projects de ho tro luong duyet 2 cap
DROP POLICY IF EXISTS projects_select ON public.projects;

CREATE POLICY projects_select
ON public.projects
FOR SELECT
TO authenticated
USING (
    (
        status = 'published'
        AND (SELECT public.get_my_role()) IN ('student', 'lecturer', 'admin')
    )
    OR (
        (SELECT public.get_my_role()) = 'student'
        AND submitted_by = (SELECT auth.uid())
    )
    OR (
        (SELECT public.get_my_role()) = 'lecturer'
        AND supervisor_id = (SELECT auth.uid())
    )
    OR (SELECT public.get_my_role()) = 'admin'
);

-- ============================================================
-- 2. RPC LAY DANH SACH GIANG VIEN HUONG DAN
-- ============================================================

CREATE OR REPLACE FUNCTION public.get_lecturers()
RETURNS TABLE (
    id UUID,
    full_name TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL
       OR NOT public.has_completed_password_change()
    THEN
        RAISE EXCEPTION 'Permission denied'
            USING ERRCODE = '42501';
    END IF;

    RETURN QUERY
    SELECT p.id, p.full_name
    FROM public.profiles AS p
    WHERE p.role = 'lecturer'
    ORDER BY p.full_name ASC, p.id ASC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_lecturers()
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.get_lecturers()
TO authenticated;

-- ============================================================
-- 3. RPC SINH VIEN GUI HOAC GUI LAI DE XUAT DE TAI
-- ============================================================

CREATE OR REPLACE FUNCTION public.submit_or_resubmit_proposal(
    p_data JSONB,
    p_project_id UUID DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_id UUID;
    v_title TEXT;
    v_supervisor_id UUID;
    v_supervisor_name TEXT;
    v_student_code TEXT;
    v_student_name TEXT;
    v_class_name TEXT;
    v_field_id UUID;
    v_year INTEGER;
    v_description TEXT;
    v_approach TEXT;
    v_department_name TEXT;
    v_technologies TEXT[];
BEGIN
    IF auth.uid() IS NULL
       OR public.get_my_role() IS DISTINCT FROM 'student'
       OR NOT public.has_completed_password_change()
    THEN
        RAISE EXCEPTION 'Permission denied'
            USING ERRCODE = '42501';
    END IF;

    IF p_data IS NULL
       OR jsonb_typeof(p_data) <> 'object'
    THEN
        RAISE EXCEPTION 'Invalid proposal data';
    END IF;

    v_title := NULLIF(btrim(p_data ->> 'title'), '');
    IF v_title IS NULL THEN
        RAISE EXCEPTION 'Project title is required';
    END IF;

    v_supervisor_id := NULLIF(btrim(p_data ->> 'supervisor_id'), '')::UUID;
    IF v_supervisor_id IS NULL THEN
        RAISE EXCEPTION 'Supervisor is required';
    END IF;

    SELECT NULLIF(btrim(p.full_name), '')
    INTO v_supervisor_name
    FROM public.profiles AS p
    WHERE p.id = v_supervisor_id
      AND p.role = 'lecturer';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Selected supervisor does not exist or is not a lecturer';
    END IF;

    SELECT
        NULLIF(btrim(p.student_code), ''),
        NULLIF(btrim(p.full_name), ''),
        NULLIF(btrim(p.class_name), '')
    INTO
        v_student_code,
        v_student_name,
        v_class_name
    FROM public.profiles AS p
    WHERE p.id = auth.uid();

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student profile not found';
    END IF;

    v_field_id := NULLIF(btrim(p_data ->> 'field_id'), '')::UUID;
    v_year := NULLIF(btrim(p_data ->> 'year'), '')::INTEGER;
    v_description := NULLIF(btrim(p_data ->> 'description'), '');
    v_approach := NULLIF(btrim(p_data ->> 'approach'), '');
    v_department_name := NULLIF(btrim(p_data ->> 'department_name'), '');
    v_technologies := ARRAY(
        SELECT btrim(elem)
        FROM jsonb_array_elements_text(
            COALESCE(p_data -> 'technologies', '[]'::JSONB)
        ) AS elem
        WHERE btrim(elem) <> ''
    );

    IF p_project_id IS NULL THEN
        INSERT INTO public.projects (
            student_code,
            student_name,
            class_name,
            title,
            supervisor_id,
            supervisor_name,
            department_name,
            field_id,
            year,
            description,
            approach,
            technologies,
            status,
            rejection_reason,
            submitted_by,
            reviewed_by,
            reviewed_at
        )
        VALUES (
            v_student_code,
            v_student_name,
            v_class_name,
            v_title,
            v_supervisor_id,
            v_supervisor_name,
            v_department_name,
            v_field_id,
            v_year,
            v_description,
            v_approach,
            COALESCE(v_technologies, '{}'),
            'pending_lecturer',
            NULL,
            auth.uid(),
            NULL,
            NULL
        )
        RETURNING id INTO v_id;
    ELSE
        UPDATE public.projects
        SET
            student_code = v_student_code,
            student_name = v_student_name,
            class_name = v_class_name,
            title = v_title,
            supervisor_id = v_supervisor_id,
            supervisor_name = v_supervisor_name,
            department_name = COALESCE(v_department_name, department_name),
            field_id = v_field_id,
            year = v_year,
            description = v_description,
            approach = v_approach,
            technologies = COALESCE(v_technologies, '{}'),
            status = 'pending_lecturer',
            rejection_reason = NULL,
            reviewed_by = NULL,
            reviewed_at = NULL
        WHERE id = p_project_id
          AND submitted_by = auth.uid()
          AND status IN ('rejected_lecturer', 'rejected_admin')
        RETURNING id INTO v_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Proposal not found or cannot be resubmitted';
        END IF;
    END IF;

    RETURN v_id;
END;
$$;

REVOKE ALL ON FUNCTION public.submit_or_resubmit_proposal(JSONB, UUID)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.submit_or_resubmit_proposal(JSONB, UUID)
TO authenticated;

-- ============================================================
-- 4. RPC GIANG VIEN XET DUYET CAP 1
-- ============================================================

CREATE OR REPLACE FUNCTION public.review_proposal_level1(
    p_project_id UUID,
    p_approve BOOLEAN,
    p_reason TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL
       OR public.get_my_role() IS DISTINCT FROM 'lecturer'
       OR NOT public.has_completed_password_change()
    THEN
        RAISE EXCEPTION 'Permission denied'
            USING ERRCODE = '42501';
    END IF;

    IF p_project_id IS NULL OR p_approve IS NULL THEN
        RAISE EXCEPTION 'Invalid review parameters';
    END IF;

    IF NOT p_approve
       AND (p_reason IS NULL OR btrim(p_reason) = '')
    THEN
        RAISE EXCEPTION 'Rejection reason is required';
    END IF;

    UPDATE public.projects
    SET
        status = CASE
            WHEN p_approve THEN 'pending_admin'
            ELSE 'rejected_lecturer'
        END,
        rejection_reason = CASE
            WHEN p_approve THEN NULL
            ELSE btrim(p_reason)
        END,
        reviewed_by = auth.uid(),
        reviewed_at = NOW()
    WHERE id = p_project_id
      AND supervisor_id = auth.uid()
      AND status = 'pending_lecturer';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Proposal not found or not awaiting lecturer review';
    END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.review_proposal_level1(UUID, BOOLEAN, TEXT)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.review_proposal_level1(UUID, BOOLEAN, TEXT)
TO authenticated;

-- ============================================================
-- 5. RPC ADMIN XET DUYET CAP 2
-- ============================================================

CREATE OR REPLACE FUNCTION public.review_proposal_level2(
    p_project_id UUID,
    p_approve BOOLEAN,
    p_reason TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL
       OR public.get_my_role() IS DISTINCT FROM 'admin'
       OR NOT public.has_completed_password_change()
    THEN
        RAISE EXCEPTION 'Permission denied'
            USING ERRCODE = '42501';
    END IF;

    IF p_project_id IS NULL OR p_approve IS NULL THEN
        RAISE EXCEPTION 'Invalid review parameters';
    END IF;

    IF NOT p_approve
       AND (p_reason IS NULL OR btrim(p_reason) = '')
    THEN
        RAISE EXCEPTION 'Rejection reason is required';
    END IF;

    UPDATE public.projects
    SET
        status = CASE
            WHEN p_approve THEN 'approved'
            ELSE 'rejected_admin'
        END,
        rejection_reason = CASE
            WHEN p_approve THEN NULL
            ELSE btrim(p_reason)
        END,
        reviewed_by = auth.uid(),
        reviewed_at = NOW()
    WHERE id = p_project_id
      AND status = 'pending_admin';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Proposal not found or not awaiting admin review';
    END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.review_proposal_level2(UUID, BOOLEAN, TEXT)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.review_proposal_level2(UUID, BOOLEAN, TEXT)
TO authenticated;

COMMIT;
