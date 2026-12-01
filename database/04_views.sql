-- =====================================================================
-- File    : 04_views.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Views (Task 4) - saved queries that act like read-only tables
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02 -> 03 -> 04 -> 05 -> 06 -> 07 -> 08
--
-- Why views?
--   * The PyQt6 app can show a ready-made table with one simple SELECT.
--   * The joins are written once and every user gets the same result.
--   * Views are named v_<what they show>.
--
-- Letter grade scale used here and in fn_letter_grade (06 file):
--   A = 80% and above, B = 70-79%, C = 60-69%, D = 50-59%, F = below 50%
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. v_student_transcript : every graded piece of work for every student
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_student_transcript;

CREATE VIEW v_student_transcript AS
SELECT st.user_id                                   AS student_id,
       st.student_number,
       u.first_name || ' ' || u.last_name           AS student_name,
       c.course_code,
       c.title                                      AS course_title,
       a.title                                      AS assignment_title,
       g.score,
       a.max_score,
       ROUND(100.0 * g.score / a.max_score, 2)      AS percentage,
       CASE
           WHEN 100.0 * g.score / a.max_score >= 80 THEN 'A'
           WHEN 100.0 * g.score / a.max_score >= 70 THEN 'B'
           WHEN 100.0 * g.score / a.max_score >= 60 THEN 'C'
           WHEN 100.0 * g.score / a.max_score >= 50 THEN 'D'
           ELSE 'F'
       END                                          AS letter_grade,
       g.graded_at
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
JOIN courses c      ON c.course_id = a.course_id
JOIN students st    ON st.user_id = s.student_id
JOIN users u        ON u.user_id = st.user_id;


-- ---------------------------------------------------------------------
-- 2. v_course_roster : who is enrolled in which course (all statuses)
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_course_roster;

CREATE VIEW v_course_roster AS
SELECT c.course_id,
       c.course_code,
       c.title                                      AS course_title,
       st.student_number,
       u.first_name || ' ' || u.last_name           AS student_name,
       d.department_name                            AS student_department,
       e.status                                     AS enrolment_status,
       e.enrolled_on
FROM enrolments e
JOIN courses c       ON c.course_id = e.course_id
JOIN students st     ON st.user_id = e.student_id
JOIN users u         ON u.user_id = st.user_id
JOIN departments d   ON d.department_id = st.department_id;


-- ---------------------------------------------------------------------
-- 3. v_lecturer_workload : courses, students and marking work per lecturer
--    Each number is worked out in its own sub-query so the joins do not
--    multiply the rows.
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_lecturer_workload;

CREATE VIEW v_lecturer_workload AS
SELECT l.user_id                                    AS lecturer_id,
       u.first_name || ' ' || u.last_name           AS lecturer_name,
       (SELECT COUNT(*)
        FROM courses c
        WHERE c.lecturer_id = l.user_id)            AS courses,
       (SELECT COUNT(*)
        FROM enrolments e
        JOIN courses c ON c.course_id = e.course_id
        WHERE c.lecturer_id = l.user_id
          AND e.status = 'active')                  AS active_enrolments,
       (SELECT COUNT(*)
        FROM assignments a
        JOIN courses c ON c.course_id = a.course_id
        WHERE c.lecturer_id = l.user_id)            AS assignments,
       (SELECT COUNT(*)
        FROM submissions s
        JOIN assignments a ON a.assignment_id = s.assignment_id
        JOIN courses c     ON c.course_id = a.course_id
        LEFT JOIN grades g ON g.submission_id = s.submission_id
        WHERE c.lecturer_id = l.user_id
          AND g.grade_id IS NULL)                   AS submissions_to_grade
FROM lecturers l
JOIN users u ON u.user_id = l.user_id;


-- ---------------------------------------------------------------------
-- 4. v_pending_submissions : submissions that still have no grade
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_pending_submissions;

CREATE VIEW v_pending_submissions AS
SELECT s.submission_id,
       c.course_code,
       a.title                                      AS assignment_title,
       u.first_name || ' ' || u.last_name           AS student_name,
       s.submitted_at,
       s.is_late,
       a.due_date,
       c.lecturer_id                                AS grader_id
FROM submissions s
JOIN assignments a  ON a.assignment_id = s.assignment_id
JOIN courses c      ON c.course_id = a.course_id
JOIN users u        ON u.user_id = s.student_id
LEFT JOIN grades g  ON g.submission_id = s.submission_id
WHERE g.grade_id IS NULL;


-- ---------------------------------------------------------------------
-- 5. v_course_performance : average result for each course
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_course_performance;

CREATE VIEW v_course_performance AS
SELECT c.course_id,
       c.course_code,
       c.title                                      AS course_title,
       COUNT(g.grade_id)                            AS graded_items,
       ROUND(AVG(100.0 * g.score / a.max_score), 2) AS average_percentage,
       ROUND(MAX(100.0 * g.score / a.max_score), 2) AS best_percentage,
       ROUND(MIN(100.0 * g.score / a.max_score), 2) AS lowest_percentage
FROM courses c
JOIN assignments a   ON a.course_id = c.course_id
JOIN submissions s   ON s.assignment_id = a.assignment_id
JOIN grades g        ON g.submission_id = s.submission_id
GROUP BY c.course_id, c.course_code, c.title;


-- ---------------------------------------------------------------------
-- Check: list the views that were created (should show 5 rows)
-- ---------------------------------------------------------------------
SELECT table_name AS view_name
FROM information_schema.views
WHERE table_schema = 'public'
ORDER BY table_name;
