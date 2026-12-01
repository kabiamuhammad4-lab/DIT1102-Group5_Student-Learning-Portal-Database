-- =====================================================================
-- File    : 05_indexes.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Indexes (Task 4) - make searches and joins faster
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02 -> 03 -> 04 -> 05 -> 06 -> 07 -> 08
--
-- What PostgreSQL already indexes for us
--   * every PRIMARY KEY and every UNIQUE constraint gets an index automatically
--     (for example the UNIQUE (student_id, course_id) on enrolments also helps
--     searches on student_id, because student_id is its first column).
--   * FOREIGN KEY columns are NOT indexed automatically. The indexes below
--     cover the foreign keys and the columns that the app searches most.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Indexes on foreign key columns (used in joins)
-- ---------------------------------------------------------------------

-- Joins from departments to students (students of a department)
CREATE INDEX IF NOT EXISTS idx_students_department   ON students (department_id);

-- Joins from lecturers to departments
CREATE INDEX IF NOT EXISTS idx_lecturers_department  ON lecturers (department_id);

-- Courses of a department, and courses taught by a lecturer
CREATE INDEX IF NOT EXISTS idx_courses_department    ON courses (department_id);
CREATE INDEX IF NOT EXISTS idx_courses_lecturer      ON courses (lecturer_id);

-- Students of a course (the unique index only helps when searching by student first)
CREATE INDEX IF NOT EXISTS idx_enrolments_course     ON enrolments (course_id);

-- Materials of a course
CREATE INDEX IF NOT EXISTS idx_materials_course      ON materials (course_id);

-- Submissions of a student (the unique index starts with assignment_id)
CREATE INDEX IF NOT EXISTS idx_submissions_student   ON submissions (student_id);

-- Grades given by a lecturer
CREATE INDEX IF NOT EXISTS idx_grades_graded_by      ON grades (graded_by);


-- ---------------------------------------------------------------------
-- Indexes on columns that are searched or sorted often
-- ---------------------------------------------------------------------

-- Search users by last name (login screens, search boxes)
CREATE INDEX IF NOT EXISTS idx_users_last_name       ON users (last_name);

-- Filter users by role
CREATE INDEX IF NOT EXISTS idx_users_role            ON users (role);

-- Find upcoming and overdue assignments
CREATE INDEX IF NOT EXISTS idx_assignments_due_date  ON assignments (due_date);

-- Look up the history of one record in the audit log
CREATE INDEX IF NOT EXISTS idx_audit_logs_record     ON audit_logs (table_name, record_id);


-- ---------------------------------------------------------------------
-- Partial index: only the active enrolments are indexed.
-- Most screens only care about active students, so this index stays small.
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_enrolments_active_course
    ON enrolments (course_id)
    WHERE status = 'active';


-- ---------------------------------------------------------------------
-- Check: list all indexes of the project
-- ---------------------------------------------------------------------
SELECT tablename, indexname
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;


-- ---------------------------------------------------------------------
-- EXPLAIN examples (for the presentation)
-- With only 18 users PostgreSQL thinks a full table scan is cheaper, so it may
-- not use the index. To show the index working we switch Seq Scan off for this
-- session, run EXPLAIN, and switch it back on. Run these lines one at a time.
-- ---------------------------------------------------------------------

-- Update the statistics so the planner has fresh numbers
ANALYZE;

-- Example 1: search users by last name
-- Without the switch you will probably see:  Seq Scan on users
EXPLAIN SELECT * FROM users WHERE last_name = 'Sesay';

SET enable_seqscan = off;
EXPLAIN SELECT * FROM users WHERE last_name = 'Sesay';
-- Expected: the plan mentions idx_users_last_name
--           (Index Scan or Bitmap Index Scan using idx_users_last_name on users)
RESET enable_seqscan;

-- Example 2: find all submissions of one student
SET enable_seqscan = off;
EXPLAIN SELECT * FROM submissions WHERE student_id = 7;
-- Expected: the plan mentions idx_submissions_student
RESET enable_seqscan;

-- Example 3: find the active students of one course (uses the partial index)
SET enable_seqscan = off;
EXPLAIN SELECT * FROM enrolments WHERE course_id = 3 AND status = 'active';
-- Expected: the plan mentions idx_enrolments_active_course
RESET enable_seqscan;
