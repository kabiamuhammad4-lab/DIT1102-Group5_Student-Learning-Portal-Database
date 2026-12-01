-- =====================================================================
-- File    : 07_triggers.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Triggers (Task 4) - rules that run automatically
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02 -> 03 -> 04 -> 05 -> 06 -> 07 -> 08
--
-- How a trigger works here
--   1. A trigger FUNCTION holds the code (named fn_...).
--   2. A TRIGGER says when to run it (named trg_...).
--   BEFORE triggers can change or refuse the row. AFTER triggers react to it.
--
-- Triggers in this file
--   trg_users_updated_at / trg_courses_updated_at : keep updated_at correct
--   trg_students_role / trg_lecturers_role / trg_admins_role : right role for the table
--   trg_submissions_late        : sets is_late from the due date
--   trg_grades_validate         : score limit and the right lecturer
--   trg_grades_audit            : writes every grade change to audit_logs
--
-- Note: if you run 02_sample_data.sql again AFTER these triggers exist, the
-- audit trigger will add 32 INSERT rows to audit_logs. To clear them, run:
--     TRUNCATE audit_logs RESTART IDENTITY;
-- =====================================================================


-- =====================================================================
-- 1. updated_at : set the time automatically when a row is changed
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_users_updated_at ON users;
CREATE TRIGGER trg_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_courses_updated_at ON courses;
CREATE TRIGGER trg_courses_updated_at
    BEFORE UPDATE ON courses
    FOR EACH ROW
    EXECUTE FUNCTION fn_set_updated_at();


-- =====================================================================
-- 2. Role check : a row in students, lecturers or admins must belong to a
--    user with the matching role. The expected role is passed to the trigger
--    as an argument (TG_ARGV[0]).
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_check_user_role()
RETURNS TRIGGER AS $$
DECLARE
    v_role VARCHAR(10);
BEGIN
    SELECT role INTO v_role
    FROM users
    WHERE user_id = NEW.user_id;

    IF v_role IS DISTINCT FROM TG_ARGV[0] THEN
        RAISE EXCEPTION 'User % has role %, but table % needs role %',
                        NEW.user_id, v_role, TG_TABLE_NAME, TG_ARGV[0];
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_students_role ON students;
CREATE TRIGGER trg_students_role
    BEFORE INSERT OR UPDATE OF user_id ON students
    FOR EACH ROW
    EXECUTE FUNCTION fn_check_user_role('student');

DROP TRIGGER IF EXISTS trg_lecturers_role ON lecturers;
CREATE TRIGGER trg_lecturers_role
    BEFORE INSERT OR UPDATE OF user_id ON lecturers
    FOR EACH ROW
    EXECUTE FUNCTION fn_check_user_role('lecturer');

DROP TRIGGER IF EXISTS trg_admins_role ON admins;
CREATE TRIGGER trg_admins_role
    BEFORE INSERT OR UPDATE OF user_id ON admins
    FOR EACH ROW
    EXECUTE FUNCTION fn_check_user_role('admin');


-- =====================================================================
-- 3. Late flag : a submission made after the due date is accepted but
--    marked is_late = true, so the lecturer can see it.
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_submissions_set_late()
RETURNS TRIGGER AS $$
DECLARE
    v_due_date TIMESTAMP;
BEGIN
    SELECT due_date INTO v_due_date
    FROM assignments
    WHERE assignment_id = NEW.assignment_id;

    NEW.is_late := (v_due_date IS NOT NULL AND NEW.submitted_at > v_due_date);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_submissions_late ON submissions;
CREATE TRIGGER trg_submissions_late
    BEFORE INSERT ON submissions
    FOR EACH ROW
    EXECUTE FUNCTION fn_submissions_set_late();


-- =====================================================================
-- 4. Grade rules : the score cannot be higher than the maximum score of the
--    assignment, and only the lecturer of the course can grade it.
--    (A CHECK constraint cannot read other tables, so a trigger is needed.)
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_grades_validate()
RETURNS TRIGGER AS $$
DECLARE
    v_max_score   NUMERIC;
    v_lecturer_id INTEGER;
BEGIN
    SELECT a.max_score, c.lecturer_id
    INTO v_max_score, v_lecturer_id
    FROM submissions s
    JOIN assignments a  ON a.assignment_id = s.assignment_id
    JOIN courses c      ON c.course_id = a.course_id
    WHERE s.submission_id = NEW.submission_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Submission % does not exist', NEW.submission_id;
    END IF;

    IF NEW.score > v_max_score THEN
        RAISE EXCEPTION 'Score % is higher than the maximum score % for this assignment',
                        NEW.score, v_max_score;
    END IF;

    IF NEW.graded_by <> v_lecturer_id THEN
        RAISE EXCEPTION 'Lecturer % does not teach the course of this submission',
                        NEW.graded_by;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_grades_validate ON grades;
CREATE TRIGGER trg_grades_validate
    BEFORE INSERT OR UPDATE ON grades
    FOR EACH ROW
    EXECUTE FUNCTION fn_grades_validate();


-- =====================================================================
-- 5. Audit log : every new, changed or deleted grade is recorded in
--    audit_logs. The old and new rows are saved as JSON text.
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_grades_audit()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit_logs (table_name, record_id, action, new_value)
        VALUES ('grades', NEW.grade_id, 'INSERT', to_jsonb(NEW)::text);
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_logs (table_name, record_id, action, old_value, new_value)
        VALUES ('grades', NEW.grade_id, 'UPDATE', to_jsonb(OLD)::text, to_jsonb(NEW)::text);
    ELSE
        INSERT INTO audit_logs (table_name, record_id, action, old_value)
        VALUES ('grades', OLD.grade_id, 'DELETE', to_jsonb(OLD)::text);
    END IF;

    RETURN NULL;   -- the return value of an AFTER trigger is ignored
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_grades_audit ON grades;
CREATE TRIGGER trg_grades_audit
    AFTER INSERT OR UPDATE OR DELETE ON grades
    FOR EACH ROW
    EXECUTE FUNCTION fn_grades_audit();


-- ---------------------------------------------------------------------
-- Check: list the triggers (should show 8 rows)
-- ---------------------------------------------------------------------
SELECT event_object_table AS table_name,
       trigger_name,
       action_timing,
       string_agg(event_manipulation, ', ' ORDER BY event_manipulation) AS events
FROM information_schema.triggers
WHERE trigger_schema = 'public'
GROUP BY event_object_table, trigger_name, action_timing
ORDER BY event_object_table, trigger_name;
