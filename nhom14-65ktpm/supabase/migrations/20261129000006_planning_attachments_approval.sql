BEGIN;

ALTER TABLE public.personal_topics
    ADD COLUMN approval_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (
        approval_status IN ('draft', 'pending', 'approved', 'rejected')
    );

CREATE INDEX idx_personal_topics_user_approval_status
    ON public.personal_topics(user_id, approval_status);

ALTER TABLE public.tasks
    ADD COLUMN reference_url TEXT,
    ADD COLUMN attachment_url TEXT,
    ADD COLUMN attachment_name TEXT;

COMMENT ON COLUMN public.tasks.attachment_url IS
    'Private task-attachments Storage object path, not a public URL.';

GRANT INSERT (reference_url, attachment_url, attachment_name)
    ON public.tasks TO authenticated;

GRANT UPDATE (reference_url, attachment_url, attachment_name)
    ON public.tasks TO authenticated;

INSERT INTO storage.buckets (id, name, public)
VALUES ('task-attachments', 'task-attachments', FALSE)
ON CONFLICT (id) DO UPDATE SET public = FALSE;

CREATE POLICY task_attachments_select_own
    ON storage.objects
    FOR SELECT
    TO authenticated
    USING (
        bucket_id = 'task-attachments'
        AND (storage.foldername(name))[1] = (SELECT auth.uid()::TEXT)
        AND (SELECT public.get_my_role()) = 'student'
    );

CREATE POLICY task_attachments_insert_own
    ON storage.objects
    FOR INSERT
    TO authenticated
    WITH CHECK (
        bucket_id = 'task-attachments'
        AND (storage.foldername(name))[1] = (SELECT auth.uid()::TEXT)
        AND (SELECT public.get_my_role()) = 'student'
    );

CREATE POLICY task_attachments_delete_own
    ON storage.objects
    FOR DELETE
    TO authenticated
    USING (
        bucket_id = 'task-attachments'
        AND (storage.foldername(name))[1] = (SELECT auth.uid()::TEXT)
        AND (SELECT public.get_my_role()) = 'student'
    );

CREATE OR REPLACE FUNCTION public.owns_approved_personal_topic(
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
        FROM public.personal_topics AS pt
        WHERE pt.id = p_topic_id
          AND pt.user_id = (SELECT auth.uid())
          AND pt.approval_status = 'approved'
          AND (SELECT public.get_my_role()) = 'student'
    );
$$;

REVOKE ALL
    ON FUNCTION public.owns_approved_personal_topic(UUID)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE
    ON FUNCTION public.owns_approved_personal_topic(UUID)
    TO authenticated;

DROP POLICY plans_insert_own ON public.plans;

CREATE POLICY plans_insert_own
    ON public.plans
    FOR INSERT
    TO authenticated
    WITH CHECK (
        public.owns_approved_personal_topic(personal_topic_id)
    );

CREATE OR REPLACE FUNCTION public.sync_personal_topic_progress(
    p_topic_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
    v_plan_count BIGINT;
    v_task_count BIGINT;
    v_done_count BIGINT;
    v_in_progress_count BIGINT;
    v_topic_status TEXT;
BEGIN
    IF p_topic_id IS NULL THEN
        RETURN;
    END IF;

    SELECT COUNT(*)
    INTO v_plan_count
    FROM public.plans AS p
    WHERE p.personal_topic_id = p_topic_id;

    IF v_plan_count = 0 THEN
        v_topic_status := 'exploring';
    ELSE
        SELECT
            COUNT(t.id),
            COUNT(t.id) FILTER (WHERE t.status = 'done'),
            COUNT(t.id) FILTER (WHERE t.status = 'in_progress')
        INTO v_task_count, v_done_count, v_in_progress_count
        FROM public.plans AS p
        LEFT JOIN public.tasks AS t ON t.plan_id = p.id
        WHERE p.personal_topic_id = p_topic_id;

        IF v_task_count > 0 AND v_task_count = v_done_count THEN
            v_topic_status := 'completed';
        ELSIF v_in_progress_count > 0 OR v_done_count > 0 THEN
            v_topic_status := 'in_progress';
        ELSE
            v_topic_status := 'preparing';
        END IF;
    END IF;

    UPDATE public.personal_topics AS pt
    SET status = v_topic_status
    WHERE pt.id = p_topic_id
      AND pt.status IS DISTINCT FROM v_topic_status;
END;
$$;

CREATE OR REPLACE FUNCTION public.sync_topic_progress_after_plan_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        PERFORM public.sync_personal_topic_progress(OLD.personal_topic_id);
        RETURN NULL;
    END IF;

    PERFORM public.sync_personal_topic_progress(NEW.personal_topic_id);

    IF TG_OP = 'UPDATE'
       AND OLD.personal_topic_id IS DISTINCT FROM NEW.personal_topic_id THEN
        PERFORM public.sync_personal_topic_progress(OLD.personal_topic_id);
    END IF;

    RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.sync_topic_progress_after_task_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
    v_old_topic_id UUID;
    v_new_topic_id UUID;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        SELECT p.personal_topic_id
        INTO v_old_topic_id
        FROM public.plans AS p
        WHERE p.id = OLD.plan_id;
    END IF;

    IF TG_OP <> 'DELETE' THEN
        SELECT p.personal_topic_id
        INTO v_new_topic_id
        FROM public.plans AS p
        WHERE p.id = NEW.plan_id;
    END IF;

    IF v_old_topic_id IS NOT NULL THEN
        PERFORM public.sync_personal_topic_progress(v_old_topic_id);
    END IF;

    IF v_new_topic_id IS NOT NULL
       AND v_new_topic_id IS DISTINCT FROM v_old_topic_id THEN
        PERFORM public.sync_personal_topic_progress(v_new_topic_id);
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER plans_sync_personal_topic_progress
    AFTER INSERT OR UPDATE OR DELETE ON public.plans
    FOR EACH ROW
    EXECUTE FUNCTION public.sync_topic_progress_after_plan_change();

CREATE TRIGGER tasks_sync_personal_topic_progress
    AFTER INSERT OR UPDATE OR DELETE ON public.tasks
    FOR EACH ROW
    EXECUTE FUNCTION public.sync_topic_progress_after_task_change();

COMMIT;
