BEGIN;
-- Abort rather than silently convert unexpected old reviews.
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM public.personal_topics WHERE approval_status NOT IN ('draft','approved') OR (approval_status='approved' AND (reviewed_by IS NOT NULL OR reviewed_at IS NOT NULL OR submitted_at IS NOT NULL))) THEN RAISE EXCEPTION 'Unexpected old approval data'; END IF;
END $$;
DROP FUNCTION public.submit_personal_topic(uuid);
DROP FUNCTION public.review_personal_topic(uuid,text,text);
DROP FUNCTION public.get_topic_review_queue();
ALTER TABLE public.personal_topics DROP CONSTRAINT chk_topic_rejection_reason, DROP CONSTRAINT personal_topics_approval_status_check;
ALTER TABLE public.personal_topics RENAME COLUMN reviewed_by TO admin_reviewed_by;
ALTER TABLE public.personal_topics RENAME COLUMN reviewed_at TO admin_reviewed_at;
ALTER TABLE public.personal_topics RENAME COLUMN rejection_reason TO admin_rejection_reason;
ALTER TABLE public.personal_topics ADD COLUMN lecturer_id uuid REFERENCES auth.users(id) ON DELETE RESTRICT, ADD COLUMN lecturer_reviewed_at timestamptz, ADD COLUMN lecturer_rejection_reason text, ADD COLUMN legacy_approval boolean NOT NULL DEFAULT false;
UPDATE public.personal_topics SET legacy_approval=true WHERE approval_status='approved';
ALTER TABLE public.personal_topics ADD CONSTRAINT personal_topics_approval_status_check CHECK (approval_status IN ('draft','pending_lecturer','rejected_lecturer','pending_admin','rejected_admin','approved')),
ADD CONSTRAINT chk_topic_two_level_metadata CHECK (
 (legacy_approval AND approval_status='approved' AND lecturer_id IS NULL AND submitted_at IS NULL AND lecturer_reviewed_at IS NULL AND admin_reviewed_by IS NULL AND admin_reviewed_at IS NULL AND lecturer_rejection_reason IS NULL AND admin_rejection_reason IS NULL)
 OR (NOT legacy_approval AND (
 (approval_status='draft' AND lecturer_id IS NULL AND submitted_at IS NULL AND lecturer_reviewed_at IS NULL AND admin_reviewed_by IS NULL AND admin_reviewed_at IS NULL AND lecturer_rejection_reason IS NULL AND admin_rejection_reason IS NULL)
 OR (approval_status<>'draft' AND lecturer_id IS NOT NULL AND submitted_at IS NOT NULL
 AND ((approval_status='pending_lecturer' AND lecturer_reviewed_at IS NULL) OR (approval_status<>'pending_lecturer' AND lecturer_reviewed_at IS NOT NULL))
 AND ((approval_status='rejected_lecturer' AND lecturer_rejection_reason IS NOT NULL AND lecturer_rejection_reason ~ '[^[:space:]]') OR (approval_status<>'rejected_lecturer' AND lecturer_rejection_reason IS NULL))
 AND ((approval_status IN ('approved','rejected_admin') AND admin_reviewed_by IS NOT NULL AND admin_reviewed_at IS NOT NULL) OR (approval_status NOT IN ('approved','rejected_admin') AND admin_reviewed_by IS NULL AND admin_reviewed_at IS NULL))
 AND ((approval_status='rejected_admin' AND admin_rejection_reason IS NOT NULL AND admin_rejection_reason ~ '[^[:space:]]') OR (approval_status<>'rejected_admin' AND admin_rejection_reason IS NULL)) ))));
ALTER TABLE public.personal_topics DROP CONSTRAINT personal_topics_reviewed_by_fkey, ADD CONSTRAINT personal_topics_admin_reviewed_by_fkey FOREIGN KEY(admin_reviewed_by) REFERENCES auth.users(id) ON DELETE RESTRICT;
DROP INDEX public.idx_personal_topics_review_queue;
CREATE INDEX idx_personal_topics_review_queue ON public.personal_topics(approval_status,submitted_at) WHERE approval_status IN ('pending_lecturer','pending_admin');
CREATE INDEX idx_personal_topics_lecturer ON public.personal_topics(lecturer_id);
CREATE UNIQUE INDEX uq_personal_topics_active_approval ON public.personal_topics(user_id) WHERE approval_status IN ('pending_lecturer','pending_admin','approved');
DROP POLICY personal_topics_insert_own ON public.personal_topics;
DROP POLICY personal_topics_update_own ON public.personal_topics;
DROP POLICY personal_topics_delete_own ON public.personal_topics;
DROP POLICY personal_topics_select_reviewer ON public.personal_topics;
CREATE POLICY personal_topics_insert_own ON public.personal_topics FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid() AND public.get_my_role()='student' AND approval_status='draft' AND status='exploring' AND NOT legacy_approval);
CREATE POLICY personal_topics_update_own ON public.personal_topics FOR UPDATE TO authenticated USING (user_id=auth.uid() AND public.get_my_role()='student' AND approval_status IN ('draft','rejected_lecturer','rejected_admin','approved')) WITH CHECK (user_id=auth.uid() AND public.get_my_role()='student' AND approval_status IN ('draft','rejected_lecturer','rejected_admin','approved'));
CREATE POLICY personal_topics_delete_own ON public.personal_topics FOR DELETE TO authenticated USING (user_id=auth.uid() AND public.get_my_role()='student' AND approval_status IN ('draft','rejected_lecturer','rejected_admin'));
CREATE POLICY personal_topics_select_reviewer ON public.personal_topics FOR SELECT TO authenticated USING ((public.get_my_role()='lecturer' AND lecturer_id=auth.uid() AND approval_status<>'draft') OR (public.get_my_role()='admin' AND approval_status IN ('pending_admin','rejected_admin','approved') AND NOT legacy_approval));
REVOKE INSERT, UPDATE ON public.personal_topics FROM PUBLIC,anon,authenticated;
REVOKE INSERT(approval_status,submitted_at,admin_reviewed_by,admin_reviewed_at,admin_rejection_reason,lecturer_id,lecturer_reviewed_at,lecturer_rejection_reason,legacy_approval), UPDATE(approval_status,submitted_at,admin_reviewed_by,admin_reviewed_at,admin_rejection_reason,lecturer_id,lecturer_reviewed_at,lecturer_rejection_reason,legacy_approval) ON public.personal_topics FROM PUBLIC,anon,authenticated;
GRANT INSERT(user_id,title,field_id,objective,approach,technologies,source) ON public.personal_topics TO authenticated;
GRANT UPDATE(title,field_id,objective,approach,technologies,status,archived_at) ON public.personal_topics TO authenticated;
GRANT SELECT ON public.personal_topics TO authenticated;
CREATE OR REPLACE FUNCTION public.guard_personal_topic_update() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$ BEGIN
 IF current_user='authenticated' THEN
 IF OLD.approval_status IN ('pending_lecturer','pending_admin') THEN RAISE EXCEPTION 'Pending topic cannot be modified'; END IF;
 IF OLD.approval_status='approved' AND (NEW.title,NEW.field_id,NEW.objective,NEW.approach,NEW.technologies) IS DISTINCT FROM (OLD.title,OLD.field_id,OLD.objective,OLD.approach,OLD.technologies) THEN RAISE EXCEPTION 'Approved topic content cannot be modified'; END IF;
 IF OLD.approval_status<>'approved' AND NEW.status IS DISTINCT FROM OLD.status THEN RAISE EXCEPTION 'Topic must be approved before updating progress'; END IF;
 END IF; RETURN NEW; END $$;
CREATE FUNCTION public.get_available_lecturers() RETURNS TABLE(id uuid,full_name text) LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$ BEGIN
 IF public.get_my_role() IS DISTINCT FROM 'student' OR NOT EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=auth.uid() AND NOT p.must_change_password) THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 RETURN QUERY SELECT p.id,p.full_name FROM public.profiles p WHERE p.role='lecturer' ORDER BY p.full_name,p.id; END $$;
CREATE FUNCTION public.submit_personal_topic(p_topic_id uuid,p_lecturer_id uuid) RETURNS public.personal_topics LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ DECLARE v_topic public.personal_topics; BEGIN
 IF public.get_my_role() IS DISTINCT FROM 'student' OR NOT EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=auth.uid() AND NOT p.must_change_password) THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=p_lecturer_id AND p.role='lecturer') THEN RAISE EXCEPTION 'Invalid lecturer'; END IF;
 UPDATE public.personal_topics SET approval_status='pending_lecturer',lecturer_id=p_lecturer_id,submitted_at=now(),lecturer_reviewed_at=NULL,lecturer_rejection_reason=NULL,admin_reviewed_by=NULL,admin_reviewed_at=NULL,admin_rejection_reason=NULL WHERE id=p_topic_id AND user_id=auth.uid() AND approval_status IN ('draft','rejected_lecturer','rejected_admin') AND archived_at IS NULL RETURNING * INTO v_topic;
 IF NOT FOUND THEN RAISE EXCEPTION 'Topic not found or cannot be submitted'; END IF; RETURN v_topic; END $$;
CREATE FUNCTION public.review_topic_as_lecturer(p_topic_id uuid,p_approval_status text,p_rejection_reason text DEFAULT NULL) RETURNS public.personal_topics LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ DECLARE v_topic public.personal_topics; BEGIN
 IF public.get_my_role() IS DISTINCT FROM 'lecturer' OR NOT EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=auth.uid() AND NOT p.must_change_password) THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 IF p_approval_status IS NULL OR p_approval_status NOT IN ('approved','rejected') THEN RAISE EXCEPTION 'Invalid decision'; END IF;
 IF p_approval_status='rejected' AND (p_rejection_reason IS NULL OR p_rejection_reason !~ '[^[:space:]]') THEN RAISE EXCEPTION 'Rejection reason is required'; END IF;
 UPDATE public.personal_topics SET approval_status=CASE WHEN p_approval_status='approved' THEN 'pending_admin' ELSE 'rejected_lecturer' END,lecturer_reviewed_at=now(),lecturer_rejection_reason=CASE WHEN p_approval_status='rejected' THEN btrim(p_rejection_reason) ELSE NULL END WHERE id=p_topic_id AND approval_status='pending_lecturer' AND archived_at IS NULL AND lecturer_id=auth.uid() RETURNING * INTO v_topic;
 IF NOT FOUND THEN RAISE EXCEPTION 'Topic not found or cannot be reviewed'; END IF; RETURN v_topic; END $$;
CREATE FUNCTION public.review_topic_as_admin(p_topic_id uuid,p_approval_status text,p_rejection_reason text DEFAULT NULL) RETURNS public.personal_topics LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ DECLARE v_topic public.personal_topics; BEGIN
 IF public.get_my_role() IS DISTINCT FROM 'admin' OR NOT EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=auth.uid() AND NOT p.must_change_password) THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 IF p_approval_status IS NULL OR p_approval_status NOT IN ('approved','rejected') THEN RAISE EXCEPTION 'Invalid decision'; END IF;
 IF p_approval_status='rejected' AND (p_rejection_reason IS NULL OR p_rejection_reason !~ '[^[:space:]]') THEN RAISE EXCEPTION 'Rejection reason is required'; END IF;
 UPDATE public.personal_topics SET approval_status=CASE WHEN p_approval_status='approved' THEN 'approved' ELSE 'rejected_admin' END,admin_reviewed_by=auth.uid(),admin_reviewed_at=now(),admin_rejection_reason=CASE WHEN p_approval_status='rejected' THEN btrim(p_rejection_reason) ELSE NULL END WHERE id=p_topic_id AND approval_status='pending_admin' AND archived_at IS NULL  RETURNING * INTO v_topic;
 IF NOT FOUND THEN RAISE EXCEPTION 'Topic not found or cannot be reviewed'; END IF; RETURN v_topic; END $$;
CREATE FUNCTION public.get_topic_review_queue() RETURNS TABLE(id uuid,user_id uuid,full_name text,student_code text,class_name text,title text,field_id uuid,objective text,approach text,technologies text[],source text,approval_status text,submitted_at timestamptz,lecturer_id uuid,lecturer_name text,lecturer_reviewed_at timestamptz) LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$ DECLARE v_role text:=public.get_my_role(); BEGIN
 IF coalesce(v_role,'') NOT IN ('lecturer','admin') OR NOT EXISTS(SELECT 1 FROM public.profiles p WHERE p.id=auth.uid() AND NOT p.must_change_password) THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 RETURN QUERY SELECT t.id,t.user_id,p.full_name,p.student_code,p.class_name,t.title,t.field_id,t.objective,t.approach,t.technologies,t.source,t.approval_status,t.submitted_at,t.lecturer_id,l.full_name,t.lecturer_reviewed_at FROM public.personal_topics t JOIN public.profiles p ON p.id=t.user_id JOIN public.profiles l ON l.id=t.lecturer_id WHERE t.archived_at IS NULL AND ((v_role='lecturer' AND t.lecturer_id=auth.uid() AND t.approval_status='pending_lecturer') OR (v_role='admin' AND t.approval_status='pending_admin')) ORDER BY t.submitted_at,t.id; END $$;
REVOKE ALL ON FUNCTION public.get_available_lecturers() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.get_available_lecturers() TO authenticated;
REVOKE ALL ON FUNCTION public.submit_personal_topic(uuid,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.submit_personal_topic(uuid,uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.review_topic_as_lecturer(uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.review_topic_as_lecturer(uuid,text,text) TO authenticated;
REVOKE ALL ON FUNCTION public.review_topic_as_admin(uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.review_topic_as_admin(uuid,text,text) TO authenticated;
REVOKE ALL ON FUNCTION public.get_topic_review_queue() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.get_topic_review_queue() TO authenticated;
-- Enforce approved-only planning immediately, including existing policies using these helpers.
CREATE OR REPLACE FUNCTION public.owns_personal_topic(p_topic_id uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$ SELECT EXISTS(SELECT 1 FROM public.personal_topics t WHERE t.id=p_topic_id AND t.user_id=auth.uid() AND t.approval_status='approved' AND public.get_my_role()='student'); $$;
CREATE OR REPLACE FUNCTION public.owns_plan(p_plan_id uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$ SELECT EXISTS(SELECT 1 FROM public.plans p WHERE p.id=p_plan_id AND public.owns_personal_topic(p.personal_topic_id)); $$;
COMMIT;
