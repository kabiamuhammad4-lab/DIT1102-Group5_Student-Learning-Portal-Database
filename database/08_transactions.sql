-- =====================================================================
-- File    : 08_transactions.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Transactions (Task 4) - BEGIN, COMMIT, ROLLBACK, SAVEPOINT
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: after 00 to 07 have been run
--
-- What a transaction is
--   A group of statements that succeed together or fail together (all or nothing).
--     BEGIN     starts the transaction
--     COMMIT    saves everything done since BEGIN
--     ROLLBACK  cancels everything done since BEGIN
--
-- How to use this file in pgAdmin
--   * Run ONE step at a time: highlight the lines of that step and press F5.
--   * In Demo 3 an error is expected on purpose. After an error inside a
--     transaction PostgreSQL refuses every command until you run ROLLBACK.
--   * Every demo ends with a clean-up, so the sample data is the same afterwards.
--   * The demos use the helper functions from 06_functions_procedures.sql.
-- =====================================================================


-- =====================================================================
-- DEMO 1 : COMMIT - enrol a student in two courses, both or none
-- =====================================================================

-- Step 1.1
BEGIN;

-- Step 1.2
CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('BIS201'));
CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('DCOMP204'));

-- Step 1.3  (inside the transaction you can already see the new rows)
SELECT c.course_code, e.status
FROM enrolments e
JOIN courses c ON c.course_id = e.course_id
WHERE e.student_id = fn_user_id('lamin.samura')
ORDER BY c.course_code;
-- Expected: 3 rows  BIS201 active, BUS101 active, DCOMP204 active

-- Step 1.4  (save the changes)
COMMIT;

-- Step 1.5  (clean-up: remove the two enrolments again)
DELETE FROM enrolments
WHERE student_id = fn_user_id('lamin.samura')
  AND course_id IN (fn_course_id('BIS201'), fn_course_id('DCOMP204'));
-- Expected: DELETE 2


-- =====================================================================
-- DEMO 2 : ROLLBACK - change your mind
-- Change a grade, look at it, then cancel the change.
-- =====================================================================

-- Step 2.1  (run steps 2.1 to 2.3 together)
BEGIN;

UPDATE grades
SET score = 10
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');

SELECT score FROM grades
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');
-- Expected: 10.00  (the change is visible inside the transaction)

-- Step 2.2
ROLLBACK;

-- Step 2.3  (the old score is back)
SELECT score FROM grades
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');
-- Expected: 18.00


-- =====================================================================
-- DEMO 3 : A transaction that fails half way and rolls back safely
-- Joseph Davies grades three PROG211 submissions in one transaction.
-- The third score (30) is higher than the maximum (25), so it fails and
-- the first two grades must NOT be kept.
-- Run each step on its own.
-- =====================================================================

-- Step 3.1
BEGIN;

-- Step 3.2  (works)
CALL sp_record_grade(fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism'),
                     fn_user_id('joseph.davies'), 20, 'Good work');

-- Step 3.3  (works)
CALL sp_record_grade(fn_submission_id('abdul.conteh', 'Assignment 2: Inheritance and Polymorphism'),
                     fn_user_id('joseph.davies'), 18, 'Fair work');

-- Step 3.4  (FAILS on purpose)
CALL sp_record_grade(fn_submission_id('aminata.bangura', 'Assignment 2: Inheritance and Polymorphism'),
                     fn_user_id('joseph.davies'), 30, 'Too high');
-- Expected error: Score 30 must be between 0 and 25.00

-- Step 3.5  (the transaction is now in a failed state, so cancel it)
ROLLBACK;

-- Step 3.6  (check: still 3 ungraded submissions, none of the grades were saved)
SELECT student_name, assignment_title
FROM v_pending_submissions
WHERE assignment_title = 'Assignment 2: Inheritance and Polymorphism'
ORDER BY student_name;
-- Expected: 3 rows  Abdul Conteh, Aminata Bangura, Fatmata Sesay


-- =====================================================================
-- DEMO 4 : SAVEPOINT - cancel only a part of a transaction
-- =====================================================================

-- Step 4.1
BEGIN;

CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('BIS201'));

-- Step 4.2
SAVEPOINT after_first_course;

CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('DCOMP204'));

-- Step 4.3  (cancel only the second enrolment)
ROLLBACK TO SAVEPOINT after_first_course;

-- Step 4.4  (keep the first enrolment)
COMMIT;

-- Step 4.5
SELECT c.course_code, e.status
FROM enrolments e
JOIN courses c ON c.course_id = e.course_id
WHERE e.student_id = fn_user_id('lamin.samura')
ORDER BY c.course_code;
-- Expected: 2 rows  BIS201 active, BUS101 active  (DCOMP204 was rolled back)

-- Step 4.6  (clean-up)
DELETE FROM enrolments
WHERE student_id = fn_user_id('lamin.samura')
  AND course_id = fn_course_id('BIS201');
-- Expected: DELETE 1


-- =====================================================================
-- Final check: the data is back to the starting point
-- =====================================================================
SELECT 'enrolments' AS table_name, COUNT(*) AS total_rows FROM enrolments
UNION ALL SELECT 'grades',      COUNT(*) FROM grades
UNION ALL SELECT 'submissions', COUNT(*) FROM submissions;
-- Expected: enrolments 36, grades 32, submissions 37
