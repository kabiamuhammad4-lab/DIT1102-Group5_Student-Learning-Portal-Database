-- =====================================================================
-- File    : 06_functions_procedures.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Functions and stored procedures (Task 4)
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02 -> 03 -> 04 -> 05 -> 06 -> 07 -> 08
--
-- Difference used in this project
--   * A FUNCTION gives back a value and is used inside a SELECT.
--       Example: SELECT fn_student_gpa(7);
--   * A PROCEDURE does an action (insert or update) and is run with CALL.
--       Example: CALL sp_enrol_student(7, 3);
--   Names: fn_ for functions, sp_ for stored procedures.
--
-- Grade scale: A = 80% and above, B = 70-79%, C = 60-69%, D = 50-59%, F = below 50%
-- Grade points: A = 4, B = 3, C = 2, D = 1, F = 0
-- =====================================================================


-- =====================================================================
-- PART 1 : Lookup helpers
-- They turn a readable name into an ID, which keeps the demo calls short.
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_user_id(p_username VARCHAR)
RETURNS INTEGER AS $$
    SELECT user_id FROM users WHERE username = p_username;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_course_id(p_course_code VARCHAR)
RETURNS INTEGER AS $$
    SELECT course_id FROM courses WHERE course_code = p_course_code;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_assignment_id(p_title VARCHAR)
RETURNS INTEGER AS $$
    SELECT assignment_id FROM assignments WHERE title = p_title;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_submission_id(p_username VARCHAR, p_assignment_title VARCHAR)
RETURNS INTEGER AS $$
    SELECT s.submission_id
    FROM submissions s
    JOIN users u        ON u.user_id = s.student_id
    JOIN assignments a  ON a.assignment_id = s.assignment_id
    WHERE u.username = p_username
      AND a.title = p_assignment_title;
$$ LANGUAGE sql STABLE;


-- =====================================================================
-- PART 2 : Functions
-- =====================================================================

-- ---------------------------------------------------------------------
-- fn_letter_grade : turns a percentage into a letter grade
-- Example: SELECT fn_letter_grade(85);   -> A
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_letter_grade(p_percentage NUMERIC)
RETURNS VARCHAR AS $$
BEGIN
    IF p_percentage IS NULL THEN
        RETURN NULL;
    ELSIF p_percentage >= 80 THEN
        RETURN 'A';
    ELSIF p_percentage >= 70 THEN
        RETURN 'B';
    ELSIF p_percentage >= 60 THEN
        RETURN 'C';
    ELSIF p_percentage >= 50 THEN
        RETURN 'D';
    ELSE
        RETURN 'F';
    END IF;
END;
$$ LANGUAGE plpgsql IMMUTABLE;


-- ---------------------------------------------------------------------
-- fn_student_average : average percentage of all graded work of a student
-- Example: SELECT fn_student_average(fn_user_id('fatmata.sesay'));
-- Returns NULL if the student has no graded work.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_student_average(p_student_id INTEGER)
RETURNS NUMERIC AS $$
    SELECT ROUND(AVG(100.0 * g.score / a.max_score), 2)
    FROM grades g
    JOIN submissions s  ON s.submission_id = g.submission_id
    JOIN assignments a  ON a.assignment_id = s.assignment_id
    WHERE s.student_id = p_student_id;
$$ LANGUAGE sql STABLE;


-- ---------------------------------------------------------------------
-- fn_student_gpa : GPA on a 4.0 scale
--   Step 1: work out the average percentage for each course.
--   Step 2: turn it into grade points (A=4, B=3, C=2, D=1, F=0).
--   Step 3: weight the points by the credit hours of the course.
-- Example: SELECT fn_student_gpa(fn_user_id('fatmata.sesay'));
-- Returns NULL if the student has no graded work.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_student_gpa(p_student_id INTEGER)
RETURNS NUMERIC AS $$
    SELECT ROUND(SUM(cp.points * cp.credit_hours)::NUMERIC
                 / NULLIF(SUM(cp.credit_hours), 0), 2)
    FROM (
        SELECT c.credit_hours,
               CASE
                   WHEN AVG(100.0 * g.score / a.max_score) >= 80 THEN 4
                   WHEN AVG(100.0 * g.score / a.max_score) >= 70 THEN 3
                   WHEN AVG(100.0 * g.score / a.max_score) >= 60 THEN 2
                   WHEN AVG(100.0 * g.score / a.max_score) >= 50 THEN 1
                   ELSE 0
               END AS points
        FROM grades g
        JOIN submissions s  ON s.submission_id = g.submission_id
        JOIN assignments a  ON a.assignment_id = s.assignment_id
        JOIN courses c      ON c.course_id = a.course_id
        WHERE s.student_id = p_student_id
        GROUP BY c.course_id, c.credit_hours
    ) AS cp;
$$ LANGUAGE sql STABLE;


-- =====================================================================
-- PART 3 : Stored procedures
-- Each procedure checks the rules first and raises an error with a clear
-- message if something is wrong. A raised error cancels the whole call,
-- so nothing is saved.
-- =====================================================================

-- ---------------------------------------------------------------------
-- sp_enrol_student : enrol a student in a course
--   * the student must exist and be active, the course must exist
--   * enrolling twice is refused
--   * a student who dropped the course earlier is made active again
-- Example: CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('BIS201'));
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_enrol_student(p_student_id INTEGER, p_course_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(10);
BEGIN
    IF NOT EXISTS (SELECT 1
                   FROM students st
                   JOIN users u ON u.user_id = st.user_id
                   WHERE st.user_id = p_student_id
                     AND u.is_active = true) THEN
        RAISE EXCEPTION 'Student % does not exist or is not active', p_student_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM courses WHERE course_id = p_course_id) THEN
        RAISE EXCEPTION 'Course % does not exist', p_course_id;
    END IF;

    SELECT status INTO v_status
    FROM enrolments
    WHERE student_id = p_student_id
      AND course_id = p_course_id;

    IF NOT FOUND THEN
        INSERT INTO enrolments (student_id, course_id)
        VALUES (p_student_id, p_course_id);
    ELSIF v_status = 'active' THEN
        RAISE EXCEPTION 'Student % is already enrolled in course %', p_student_id, p_course_id;
    ELSE
        UPDATE enrolments
        SET status = 'active',
            enrolled_on = current_date
        WHERE student_id = p_student_id
          AND course_id = p_course_id;
    END IF;
END;
$$;


-- ---------------------------------------------------------------------
-- sp_submit_assignment : a student submits an assignment
--   * the assignment must exist
--   * the student must be actively enrolled in the course of the assignment
--   * only one submission per student per assignment
--   * there must be an answer or a file
-- The is_late flag is set by a trigger (see 07_triggers.sql).
-- Example: CALL sp_submit_assignment(fn_assignment_id('Assignment 3: Triggers and Procedures'),
--                                    fn_user_id('isatu.mansaray'), 'My answer');
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_submit_assignment(
    p_assignment_id INTEGER,
    p_student_id    INTEGER,
    p_answer_text   TEXT,
    p_file_url      TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_course_id INTEGER;
BEGIN
    SELECT course_id INTO v_course_id
    FROM assignments
    WHERE assignment_id = p_assignment_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Assignment % does not exist', p_assignment_id;
    END IF;

    IF NOT EXISTS (SELECT 1
                   FROM enrolments
                   WHERE student_id = p_student_id
                     AND course_id = v_course_id
                     AND status = 'active') THEN
        RAISE EXCEPTION 'Student % is not actively enrolled in the course of assignment %',
                        p_student_id, p_assignment_id;
    END IF;

    IF EXISTS (SELECT 1
               FROM submissions
               WHERE assignment_id = p_assignment_id
                 AND student_id = p_student_id) THEN
        RAISE EXCEPTION 'Student % has already submitted assignment %',
                        p_student_id, p_assignment_id;
    END IF;

    IF p_answer_text IS NULL AND p_file_url IS NULL THEN
        RAISE EXCEPTION 'A submission needs an answer or a file';
    END IF;

    INSERT INTO submissions (assignment_id, student_id, answer_text, file_url)
    VALUES (p_assignment_id, p_student_id, p_answer_text, p_file_url);
END;
$$;


-- ---------------------------------------------------------------------
-- sp_record_grade : a lecturer grades a submission (or changes a grade)
--   * the submission must exist
--   * the lecturer must teach the course
--   * the score must be between 0 and the maximum score of the assignment
-- If the submission already has a grade, the grade is updated.
-- Example: CALL sp_record_grade(fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism'),
--                               fn_user_id('joseph.davies'), 23, 'Good work');
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_record_grade(
    p_submission_id INTEGER,
    p_lecturer_id   INTEGER,
    p_score         NUMERIC,
    p_feedback      TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_course_lecturer INTEGER;
    v_max_score       NUMERIC;
BEGIN
    SELECT c.lecturer_id, a.max_score
    INTO v_course_lecturer, v_max_score
    FROM submissions s
    JOIN assignments a  ON a.assignment_id = s.assignment_id
    JOIN courses c      ON c.course_id = a.course_id
    WHERE s.submission_id = p_submission_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Submission % does not exist', p_submission_id;
    END IF;

    IF v_course_lecturer <> p_lecturer_id THEN
        RAISE EXCEPTION 'Lecturer % does not teach the course of this submission', p_lecturer_id;
    END IF;

    IF p_score < 0 OR p_score > v_max_score THEN
        RAISE EXCEPTION 'Score % must be between 0 and %', p_score, v_max_score;
    END IF;

    INSERT INTO grades (submission_id, score, feedback, graded_by)
    VALUES (p_submission_id, p_score, p_feedback, p_lecturer_id)
    ON CONFLICT (submission_id) DO UPDATE
    SET score     = EXCLUDED.score,
        feedback  = EXCLUDED.feedback,
        graded_by = EXCLUDED.graded_by,
        graded_at = now();
END;
$$;


-- ---------------------------------------------------------------------
-- Check: list the functions and procedures that were created
-- (should show 7 functions and 3 procedures at this point)
-- ---------------------------------------------------------------------
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'public'
  AND (routine_name LIKE 'fn\_%' OR routine_name LIKE 'sp\_%')
ORDER BY routine_type, routine_name;
