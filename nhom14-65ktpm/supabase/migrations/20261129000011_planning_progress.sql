BEGIN;

ALTER TABLE public.tasks
    ADD COLUMN reference_url TEXT;

GRANT INSERT (reference_url)
    ON public.tasks TO authenticated;

GRANT UPDATE (reference_url)
    ON public.tasks TO authenticated;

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
      AND pt.approval_status = 'approved'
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

DO $$
DECLARE
    v_topic_id UUID;
BEGIN
    FOR v_topic_id IN
        SELECT id
        FROM public.personal_topics
        WHERE approval_status = 'approved'
    LOOP
        PERFORM public.sync_personal_topic_progress(v_topic_id);
    END LOOP;
END;
$$;

COMMIT;
