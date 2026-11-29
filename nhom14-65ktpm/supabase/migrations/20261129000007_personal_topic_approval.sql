
-- ============================================================
-- MIGRATION 07: PERSONAL TOPIC APPROVAL
-- Du an: PTUDDD - Nhom 14 - 65KTPM
-- Phu trach: TV1
-- ============================================================

BEGIN;

-- ============================================================
-- 1. BO SUNG CAC COT XET DUYET
-- ============================================================

ALTER TABLE public.personal_topics
ADD COLUMN approval_status TEXT NOT NULL DEFAULT 'draft'
    CHECK (
        approval_status IN (
            'draft',
            'pending',
            'approved',
            'rejected'
        )
    ),
ADD COLUMN submitted_at TIMESTAMPTZ,
ADD COLUMN reviewed_by UUID
    REFERENCES auth.users(id) ON DELETE SET NULL,
ADD COLUMN reviewed_at TIMESTAMPTZ,
ADD COLUMN rejection_reason TEXT;

-- ============================================================
-- 2. BAO TOAN DU LIEU KIEM THU CU
-- De tai da co ke hoach duoc chuyen sang approved.
-- Khong tao thong tin nguoi duyet gia.
-- ============================================================

UPDATE public.personal_topics AS t
SET approval_status = 'approved'
WHERE EXISTS (
    SELECT 1
    FROM public.plans AS p
    WHERE p.personal_topic_id = t.id
);

-- ============================================================
-- 3. RANG BUOC LY DO TU CHOI
-- ============================================================

ALTER TABLE public.personal_topics
ADD CONSTRAINT chk_topic_rejection_reason
CHECK (
    (
        approval_status = 'rejected'
        AND rejection_reason IS NOT NULL
        AND btrim(rejection_reason) <> ''
    )
    OR
    (
        approval_status <> 'rejected'
        AND rejection_reason IS NULL
    )
);

-- ============================================================
-- 4. INDEX HO TRO XET DUYET
-- ============================================================

CREATE INDEX idx_personal_topics_approval_status
ON public.personal_topics(approval_status);

CREATE INDEX idx_personal_topics_review_queue
ON public.personal_topics(submitted_at)
WHERE approval_status = 'pending';

CREATE INDEX idx_personal_topics_reviewed_by
ON public.personal_topics(reviewed_by);

-- ============================================================
-- 5. CAP NHAT RLS CHO SINH VIEN
-- ============================================================

DROP POLICY personal_topics_insert_own
ON public.personal_topics;

CREATE POLICY personal_topics_insert_own
ON public.personal_topics
FOR INSERT
TO authenticated
WITH CHECK (
    user_id = (SELECT auth.uid())
    AND (SELECT public.get_my_role()) = 'student'
    AND approval_status = 'draft'
    AND status = 'exploring'
    AND submitted_at IS NULL
    AND reviewed_by IS NULL
    AND reviewed_at IS NULL
    AND rejection_reason IS NULL
);

DROP POLICY personal_topics_update_own
ON public.personal_topics;

CREATE POLICY personal_topics_update_own
ON public.personal_topics
FOR UPDATE
TO authenticated
USING (
    user_id = (SELECT auth.uid())
    AND (SELECT public.get_my_role()) = 'student'
    AND approval_status IN (
        'draft',
        'rejected',
        'approved'
    )
)
WITH CHECK (
    user_id = (SELECT auth.uid())
    AND (SELECT public.get_my_role()) = 'student'
    AND approval_status IN (
        'draft',
        'rejected',
        'approved'
    )
);

DROP POLICY personal_topics_delete_own
ON public.personal_topics;

CREATE POLICY personal_topics_delete_own
ON public.personal_topics
FOR DELETE
TO authenticated
USING (
    user_id = (SELECT auth.uid())
    AND (SELECT public.get_my_role()) = 'student'
    AND approval_status IN ('draft', 'rejected')
);

-- ============================================================
-- 6. GV VA ADMIN XEM DE TAI DA GUI XET DUYET
-- Khong duoc xem ban nhap rieng tu.
-- ============================================================

CREATE POLICY personal_topics_select_reviewer
ON public.personal_topics
FOR SELECT
TO authenticated
USING (
    (SELECT public.get_my_role())
        IN ('lecturer', 'admin')
    AND approval_status IN (
        'pending',
        'approved',
        'rejected'
    )
);

-- ============================================================
-- 7. BAO VE NOI DUNG VA TRANG THAI THUC HIEN
-- ============================================================

CREATE FUNCTION public.guard_personal_topic_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    -- Chi kiem tra cac cap nhat truc tiep tu client.
    -- RPC SECURITY DEFINER xu ly chuyen trang thai.

    IF current_user = 'authenticated' THEN

        IF OLD.approval_status = 'pending' THEN
            RAISE EXCEPTION
                'Pending topic cannot be modified';
        END IF;

        IF OLD.approval_status = 'approved' THEN
            IF NEW.title IS DISTINCT FROM OLD.title
                OR NEW.field_id IS DISTINCT FROM OLD.field_id
                OR NEW.objective IS DISTINCT FROM OLD.objective
                OR NEW.approach IS DISTINCT FROM OLD.approach
                OR NEW.technologies IS DISTINCT FROM OLD.technologies
            THEN
                RAISE EXCEPTION
                    'Approved topic content cannot be modified';
            END IF;
        END IF;

        IF OLD.approval_status <> 'approved'
            AND NEW.status IS DISTINCT FROM OLD.status
        THEN
            RAISE EXCEPTION
                'Topic must be approved before updating progress';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER personal_topics_guard_update
BEFORE UPDATE ON public.personal_topics
FOR EACH ROW
EXECUTE FUNCTION public.guard_personal_topic_update();

-- ============================================================
-- 8. RPC SINH VIEN GUI XET DUYET
-- ============================================================

CREATE FUNCTION public.submit_personal_topic(
    p_topic_id UUID
)
RETURNS public.personal_topics
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_topic public.personal_topics;
BEGIN
    IF auth.uid() IS NULL
        OR public.get_my_role() IS DISTINCT FROM 'student'
    THEN
        RAISE EXCEPTION 'Access denied';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND must_change_password = FALSE
    ) THEN
        RAISE EXCEPTION 'Password change required';
    END IF;

    UPDATE public.personal_topics
    SET
        approval_status = 'pending',
        submitted_at = NOW(),
        reviewed_by = NULL,
        reviewed_at = NULL,
        rejection_reason = NULL
    WHERE id = p_topic_id
      AND user_id = auth.uid()
      AND approval_status IN ('draft', 'rejected')
      AND archived_at IS NULL
    RETURNING * INTO v_topic;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Topic not found or cannot be submitted';
    END IF;

    RETURN v_topic;
END;
$$;

-- ============================================================
-- 9. RPC GV/ADMIN XET DUYET DE TAI
-- ============================================================

CREATE FUNCTION public.review_personal_topic(
    p_topic_id UUID,
    p_approval_status TEXT,
    p_rejection_reason TEXT DEFAULT NULL
)
RETURNS public.personal_topics
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    v_topic public.personal_topics;
BEGIN
    IF auth.uid() IS NULL
        OR COALESCE(public.get_my_role(), '')
            NOT IN ('lecturer', 'admin')
    THEN
        RAISE EXCEPTION 'Access denied';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = auth.uid()
          AND must_change_password = FALSE
    ) THEN
        RAISE EXCEPTION 'Password change required';
    END IF;

    IF p_approval_status IS NULL
        OR p_approval_status NOT IN (
            'approved',
            'rejected'
        )
    THEN
        RAISE EXCEPTION 'Invalid approval status';
    END IF;

    IF p_approval_status = 'rejected'
        AND NULLIF(btrim(p_rejection_reason), '') IS NULL
    THEN
        RAISE EXCEPTION 'Rejection reason is required';
    END IF;

    UPDATE public.personal_topics
    SET
        approval_status = p_approval_status,
        reviewed_by = auth.uid(),
        reviewed_at = NOW(),
        rejection_reason = CASE
            WHEN p_approval_status = 'rejected'
                THEN btrim(p_rejection_reason)
            ELSE NULL
        END
    WHERE id = p_topic_id
      AND approval_status = 'pending'
      AND archived_at IS NULL
    RETURNING * INTO v_topic;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Topic not found or already reviewed';
    END IF;

    RETURN v_topic;
END;
$$;

-- ============================================================
-- 10. RPC DANH SACH DE TAI CHO XET DUYET
-- ============================================================

CREATE FUNCTION public.get_topic_review_queue()
RETURNS TABLE (
    id UUID,
    user_id UUID,
    full_name TEXT,
    student_code TEXT,
    class_name TEXT,
    title TEXT,
    field_id UUID,
    objective TEXT,
    approach TEXT,
    technologies TEXT[],
    source TEXT,
    approval_status TEXT,
    submitted_at TIMESTAMPTZ
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() IS NULL
        OR COALESCE(public.get_my_role(), '')
            NOT IN ('lecturer', 'admin')
    THEN
        RAISE EXCEPTION 'Access denied';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.must_change_password = FALSE
    ) THEN
        RAISE EXCEPTION 'Password change required';
    END IF;

    RETURN QUERY
    SELECT
        t.id,
        t.user_id,
        p.full_name,
        p.student_code,
        p.class_name,
        t.title,
        t.field_id,
        t.objective,
        t.approach,
        t.technologies,
        t.source,
        t.approval_status,
        t.submitted_at
    FROM public.personal_topics t
    JOIN public.profiles p
        ON p.id = t.user_id
    WHERE t.approval_status = 'pending'
      AND t.archived_at IS NULL
    ORDER BY t.submitted_at ASC;
END;
$$;

-- ============================================================
-- 11. BAO VE QUYEN THUC THI FUNCTION
-- ============================================================

REVOKE ALL ON FUNCTION
    public.guard_personal_topic_update()
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION
    public.submit_personal_topic(UUID)
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION
    public.review_personal_topic(UUID, TEXT, TEXT)
FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION
    public.get_topic_review_queue()
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.submit_personal_topic(UUID)
TO authenticated;

GRANT EXECUTE ON FUNCTION
    public.review_personal_topic(UUID, TEXT, TEXT)
TO authenticated;

GRANT EXECUTE ON FUNCTION
    public.get_topic_review_queue()
TO authenticated;

-- ============================================================
-- 12. BAO VE CAC COT XET DUYET
-- ============================================================

REVOKE INSERT (
    approval_status,
    submitted_at,
    reviewed_by,
    reviewed_at,
    rejection_reason
)
ON public.personal_topics
FROM PUBLIC, anon, authenticated;

REVOKE UPDATE (
    approval_status,
    submitted_at,
    reviewed_by,
    reviewed_at,
    rejection_reason
)
ON public.personal_topics
FROM PUBLIC, anon, authenticated;

COMMIT;
