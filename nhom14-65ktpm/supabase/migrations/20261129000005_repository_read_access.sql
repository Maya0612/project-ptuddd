BEGIN;

GRANT SELECT (
    student_code,
    student_name,
    class_name,
    supervisor_name,
    department_name
)
ON public.projects
TO authenticated;

COMMIT;
