-- ============================================================
-- MIGRATION 06: ACCOUNT MANAGEMENT
-- Du an: PTUDDD - Nhom 14 - 65KTPM
-- Phu trach: TV1
-- ============================================================

BEGIN;

-- 1. Bo sung trang thai bat buoc doi mat khau

ALTER TABLE public.profiles
ADD COLUMN must_change_password BOOLEAN
NOT NULL DEFAULT FALSE;

-- 2. Tai khoan tao moi phai doi mat khau

ALTER TABLE public.profiles
ALTER COLUMN must_change_password SET DEFAULT TRUE;

-- 3. Dam bao ma sinh vien khong trung lap

CREATE UNIQUE INDEX uq_profiles_student_code
ON public.profiles (TRIM(student_code))
WHERE role = 'student'
  AND NULLIF(TRIM(student_code), '') IS NOT NULL;

-- 4. Thu hoi quyen tu sua thong tin dinh danh

REVOKE UPDATE ON TABLE public.profiles
FROM authenticated, anon, PUBLIC;

REVOKE UPDATE (
    full_name,
    student_code,
    class_name
)
ON public.profiles
FROM authenticated, anon, PUBLIC;

-- 5. Xoa policy tu cap nhat ho so

DROP POLICY IF EXISTS profiles_update_own
ON public.profiles;

COMMIT;