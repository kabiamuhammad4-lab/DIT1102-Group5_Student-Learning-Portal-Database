-- =====================================================================
-- File    : 03_queries.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Demo queries for Task 3 (SQL Development)
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02 -> 03
--
-- How to use this file
--   * Do not run the whole file at once in pgAdmin, because it only shows the
--     result of the last query. Highlight ONE query and press F5.
--   * Every query has a short comment and the result you should expect
--     with the sample data from 02_sample_data.sql.
--   * Sections A to D only read data. Section E changes data, but it puts
--     everything back at the end, so the database ends up as it started.
-- =====================================================================


-- =====================================================================
-- A. SELECT with WHERE and ORDER BY
-- =====================================================================

-- Q1. All departments
-- Lists every department in alphabetical order.
SELECT department_id, department_name
FROM departments
ORDER BY department_name;

-- Expected result: 3 rows
-- department_id | department_name
-- 3 | Business Management
-- 2 | Information Technology
-- 1 | Software Engineering

-- Q2. Active Software Engineering students
-- Shows the active students of one department, highest year first.
SELECT s.student_number, u.first_name, u.last_name, s.year_of_study
FROM students s
JOIN users u        ON u.user_id = s.user_id
JOIN departments d  ON d.department_id = s.department_id
WHERE d.department_name = 'Software Engineering'
  AND u.is_active = true
ORDER BY s.year_of_study DESC, u.last_name, u.first_name;

-- Expected result: 5 rows
-- student_number | first_name | last_name | year_of_study
-- STU-2026-005 | Mariama | Koroma | 3
-- STU-2026-003 | Aminata | Bangura | 2
-- STU-2026-002 | Abdul | Conteh | 2
-- STU-2026-001 | Fatmata | Sesay | 2
-- STU-2026-004 | Ibrahim | Turay | 1

-- Q3. Courses with 4 or more credit hours
-- Filters courses by credit hours, biggest first.
SELECT course_code, title, credit_hours
FROM courses
WHERE credit_hours >= 4
ORDER BY credit_hours DESC, course_code;

-- Expected result: 3 rows
-- course_code | title | credit_hours
-- DCOMP114 | Database Systems | 4
-- PROG101 | Programming Fundamentals | 4
-- PROG211 | Object-Oriented Programming 1 | 4

-- Q4. Assignments due in December 2026
-- Finds assignments that are still open, using a date filter.
SELECT a.title, c.course_code, a.due_date, a.max_score
FROM assignments a
JOIN courses c ON c.course_id = a.course_id
WHERE a.due_date >= '2026-12-01'
ORDER BY a.due_date;

-- Expected result: 2 rows
-- title | course_code | due_date | max_score
-- Information System Proposal | BIS201 | 2026-12-11 17:00:00 | 30.00
-- Assignment 3: Triggers and Procedures | DCOMP114 | 2026-12-18 17:00:00 | 20.00

-- Q5. Users whose last name starts with J or K
-- Uses LIKE to search names.
SELECT first_name, last_name, role
FROM users
WHERE last_name LIKE 'J%' OR last_name LIKE 'K%'
ORDER BY last_name, first_name;

-- Expected result: 5 rows
-- first_name | last_name | role
-- Mabinty | Jalloh | admin
-- Sorie | Jalloh | student
-- Isata | Kallon | lecturer
-- Hawa | Kanu | student
-- Mariama | Koroma | student

-- Q6. Materials uploaded in October 2026
-- Filters a timestamp column with a date range.
SELECT c.course_code, m.title, m.uploaded_at
FROM materials m
JOIN courses c ON c.course_id = m.course_id
WHERE m.uploaded_at >= '2026-10-01' AND m.uploaded_at < '2026-11-01'
ORDER BY m.uploaded_at;

-- Expected result: 8 rows
-- course_code | title | uploaded_at
-- BUS101 | Week 2: Leadership Styles | 2026-10-01 10:15:00
-- MATH102 | Week 2: Matrices with Python | 2026-10-01 12:00:00
-- PROG101 | Week 3: Loops and Functions | 2026-10-06 10:30:00
-- CYB101 | Week 3: Common Cyber Threats | 2026-10-08 09:30:00
-- BIS201 | Week 3: Information Systems in Business | 2026-10-08 13:00:00
-- PROG211 | Lecture 4: Inheritance and Polymorphism | 2026-10-14 08:45:00
-- DCOMP114 | Week 4: Normalisation Notes | 2026-10-14 14:00:00
-- DCOMP114 | Week 6: SQL Joins Practice Sheet | 2026-10-28 10:00:00


-- =====================================================================
-- B. INNER JOIN and LEFT JOIN
-- =====================================================================

-- Q7. Courses with their lecturer and department
-- INNER JOIN across courses, lecturers, users and departments.
SELECT c.course_code, c.title,
       u.first_name || ' ' || u.last_name AS lecturer,
       d.department_name
FROM courses c
JOIN lecturers l   ON l.user_id = c.lecturer_id
JOIN users u       ON u.user_id = l.user_id
JOIN departments d ON d.department_id = c.department_id
ORDER BY c.course_code;

-- Expected result: 10 rows
-- course_code | title | lecturer | department_name
-- BIS201 | Business Information Systems | Hannah Thomas | Business Management
-- BUS101 | Principles of Management | Hannah Thomas | Business Management
-- CYB101 | Introduction to Cybersecurity | Emmanuel Cole | Information Technology
-- DCOMP114 | Database Systems | Isata Kallon | Software Engineering
-- DCOMP204 | Web Design | Emmanuel Cole | Information Technology
-- MATH102 | Computerized Mathematics | Isata Kallon | Software Engineering
-- NET101 | Computer Networks | Emmanuel Cole | Information Technology
-- PROG101 | Programming Fundamentals | Joseph Davies | Software Engineering
-- PROG211 | Object-Oriented Programming 1 | Joseph Davies | Software Engineering
-- SWE201 | Software Engineering Principles | Isata Kallon | Software Engineering

-- Q8. Active enrolments with student and course
-- Shows which student takes which course (dropped enrolments are left out).
SELECT u.first_name || ' ' || u.last_name AS student,
       c.course_code, c.title, e.enrolled_on
FROM enrolments e
JOIN students s ON s.user_id = e.student_id
JOIN users u    ON u.user_id = s.user_id
JOIN courses c  ON c.course_id = e.course_id
WHERE e.status = 'active'
ORDER BY u.last_name, u.first_name, c.course_code;

-- Expected result: 35 rows (first 12 shown)
-- student | course_code | title | enrolled_on
-- Alhaji Bah | CYB101 | Introduction to Cybersecurity | 2026-09-21
-- Alhaji Bah | DCOMP204 | Web Design | 2026-09-22
-- Alhaji Bah | NET101 | Computer Networks | 2026-09-21
-- Aminata Bangura | DCOMP114 | Database Systems | 2026-09-21
-- Aminata Bangura | MATH102 | Computerized Mathematics | 2026-09-22
-- Aminata Bangura | PROG211 | Object-Oriented Programming 1 | 2026-09-21
-- Aminata Bangura | SWE201 | Software Engineering Principles | 2026-09-22
-- Abdul Conteh | DCOMP114 | Database Systems | 2026-09-21
-- Abdul Conteh | PROG101 | Programming Fundamentals | 2026-09-21
-- Abdul Conteh | PROG211 | Object-Oriented Programming 1 | 2026-09-21
-- Abdul Conteh | SWE201 | Software Engineering Principles | 2026-09-22
-- Musa Fofanah | BIS201 | Business Information Systems | 2026-09-21

-- Q9. Late submissions
-- Lists submissions that came in after the due date.
SELECT u.first_name || ' ' || u.last_name AS student,
       a.title AS assignment, a.due_date, s.submitted_at
FROM submissions s
JOIN students st    ON st.user_id = s.student_id
JOIN users u        ON u.user_id = st.user_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
WHERE s.is_late = true
ORDER BY s.submitted_at;

-- Expected result: 8 rows
-- student | assignment | due_date | submitted_at
-- Ibrahim Turay | Lab 1: Variables and Loops | 2026-10-02 17:00:00 | 2026-10-02 17:20:00
-- Aminata Bangura | Assignment 1: Classes and Objects | 2026-10-09 17:00:00 | 2026-10-09 17:50:00
-- Aminata Bangura | Assignment 1: ERD and Normalisation | 2026-10-16 17:00:00 | 2026-10-16 18:30:00
-- Alhaji Bah | Network Topology Report | 2026-10-28 17:00:00 | 2026-10-29 08:00:00
-- Hawa Kanu | Cyber Threats in Sierra Leone | 2026-11-06 17:00:00 | 2026-11-07 10:00:00
-- Mariama Koroma | Assignment 2: SQL Queries | 2026-11-13 17:00:00 | 2026-11-14 08:05:00
-- Kadiatu Swaray | Landing Page Design | 2026-11-18 17:00:00 | 2026-11-19 09:00:00
-- Aminata Bangura | Assignment 2: Inheritance and Polymorphism | 2026-11-20 17:00:00 | 2026-11-21 09:30:00

-- Q10. Students with no submissions (LEFT JOIN)
-- A LEFT JOIN keeps every student, and the IS NULL test keeps only those with no match.
SELECT st.student_number, u.first_name, u.last_name
FROM students st
JOIN users u            ON u.user_id = st.user_id
LEFT JOIN submissions s ON s.student_id = st.user_id
WHERE s.submission_id IS NULL;

-- Expected result: 1 row
-- student_number | first_name | last_name
-- STU-2026-012 | Lamin | Samura

-- Q11. Assignments that nobody has submitted yet (LEFT JOIN)
-- Finds open assignments with no submissions.
SELECT c.course_code, a.title, a.due_date
FROM assignments a
JOIN courses c           ON c.course_id = a.course_id
LEFT JOIN submissions s  ON s.assignment_id = a.assignment_id
WHERE s.submission_id IS NULL
ORDER BY a.due_date;

-- Expected result: 2 rows
-- course_code | title | due_date
-- BIS201 | Information System Proposal | 2026-12-11 17:00:00
-- DCOMP114 | Assignment 3: Triggers and Procedures | 2026-12-18 17:00:00

-- Q12. Submissions waiting to be graded (LEFT JOIN)
-- Shows submissions that have no grade yet.
SELECT u.first_name || ' ' || u.last_name AS student,
       a.title AS assignment, s.submitted_at
FROM submissions s
JOIN users u        ON u.user_id = s.student_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
LEFT JOIN grades g  ON g.submission_id = s.submission_id
WHERE g.grade_id IS NULL
ORDER BY a.title, u.last_name;

-- Expected result: 5 rows
-- student | assignment | submitted_at
-- Aminata Bangura | Assignment 2: Inheritance and Polymorphism | 2026-11-21 09:30:00
-- Abdul Conteh | Assignment 2: Inheritance and Polymorphism | 2026-11-20 16:10:00
-- Fatmata Sesay | Assignment 2: Inheritance and Polymorphism | 2026-11-19 21:00:00
-- Hawa Kanu | Landing Page Design | 2026-11-18 16:40:00
-- Kadiatu Swaray | Landing Page Design | 2026-11-19 09:00:00

-- Q13. Every lecturer with the courses they teach (LEFT JOIN)
-- One row per lecturer and course. A lecturer without a course would still appear.
SELECT u.first_name || ' ' || u.last_name AS lecturer,
       c.course_code, c.title
FROM lecturers l
JOIN users u         ON u.user_id = l.user_id
LEFT JOIN courses c  ON c.lecturer_id = l.user_id
ORDER BY u.last_name, c.course_code;

-- Expected result: 10 rows
-- lecturer | course_code | title
-- Emmanuel Cole | CYB101 | Introduction to Cybersecurity
-- Emmanuel Cole | DCOMP204 | Web Design
-- Emmanuel Cole | NET101 | Computer Networks
-- Joseph Davies | PROG101 | Programming Fundamentals
-- Joseph Davies | PROG211 | Object-Oriented Programming 1
-- Isata Kallon | DCOMP114 | Database Systems
-- Isata Kallon | MATH102 | Computerized Mathematics
-- Isata Kallon | SWE201 | Software Engineering Principles
-- Hannah Thomas | BIS201 | Business Information Systems
-- Hannah Thomas | BUS101 | Principles of Management

-- Q14. Course codes taught by each lecturer on one line
-- STRING_AGG joins the course codes of each lecturer into one text value.
SELECT u.first_name || ' ' || u.last_name AS lecturer,
       STRING_AGG(c.course_code, ', ' ORDER BY c.course_code) AS courses
FROM lecturers l
JOIN users u    ON u.user_id = l.user_id
JOIN courses c  ON c.lecturer_id = l.user_id
GROUP BY u.user_id, u.first_name, u.last_name
ORDER BY u.last_name;

-- Expected result: 4 rows
-- lecturer | courses
-- Emmanuel Cole | CYB101, DCOMP204, NET101
-- Joseph Davies | PROG101, PROG211
-- Isata Kallon | DCOMP114, MATH102, SWE201
-- Hannah Thomas | BIS201, BUS101


-- =====================================================================
-- C. GROUP BY, HAVING and aggregate functions
-- =====================================================================

-- Q15. Number of active students per course
-- COUNT with GROUP BY.
SELECT c.course_code, c.title, COUNT(e.enrolment_id) AS active_students
FROM courses c
LEFT JOIN enrolments e ON e.course_id = c.course_id AND e.status = 'active'
GROUP BY c.course_id, c.course_code, c.title
ORDER BY active_students DESC, c.course_code;

-- Expected result: 10 rows
-- course_code | title | active_students
-- DCOMP114 | Database Systems | 6
-- CYB101 | Introduction to Cybersecurity | 4
-- DCOMP204 | Web Design | 4
-- PROG101 | Programming Fundamentals | 4
-- PROG211 | Object-Oriented Programming 1 | 4
-- BUS101 | Principles of Management | 3
-- NET101 | Computer Networks | 3
-- SWE201 | Software Engineering Principles | 3
-- BIS201 | Business Information Systems | 2
-- MATH102 | Computerized Mathematics | 2

-- Q16. Courses with 4 or more active students
-- HAVING filters the groups after they are counted.
SELECT c.course_code, c.title, COUNT(*) AS active_students
FROM courses c
JOIN enrolments e ON e.course_id = c.course_id
WHERE e.status = 'active'
GROUP BY c.course_id, c.course_code, c.title
HAVING COUNT(*) >= 4
ORDER BY active_students DESC, c.course_code;

-- Expected result: 5 rows
-- course_code | title | active_students
-- DCOMP114 | Database Systems | 6
-- CYB101 | Introduction to Cybersecurity | 4
-- DCOMP204 | Web Design | 4
-- PROG101 | Programming Fundamentals | 4
-- PROG211 | Object-Oriented Programming 1 | 4

-- Q17. Average score per course
-- AVG, COUNT and ROUND over graded work. The percentage column makes courses with different maximum scores comparable.
SELECT c.course_code, c.title,
       COUNT(g.grade_id) AS graded_items,
       ROUND(AVG(g.score), 2) AS average_score,
       ROUND(AVG(100.0 * g.score / a.max_score), 2) AS average_percentage
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
JOIN courses c      ON c.course_id = a.course_id
GROUP BY c.course_id, c.course_code, c.title
ORDER BY average_percentage DESC, c.course_code;

-- Expected result: 9 rows
-- course_code | title | graded_items | average_score | average_percentage
-- MATH102 | Computerized Mathematics | 2 | 13.50 | 90.00
-- SWE201 | Software Engineering Principles | 3 | 24.33 | 81.11
-- PROG211 | Object-Oriented Programming 1 | 4 | 20.25 | 81.00
-- BUS101 | Principles of Management | 2 | 16.00 | 80.00
-- DCOMP114 | Database Systems | 8 | 16.00 | 80.00
-- DCOMP204 | Web Design | 2 | 20.00 | 80.00
-- PROG101 | Programming Fundamentals | 4 | 8.00 | 80.00
-- CYB101 | Introduction to Cybersecurity | 4 | 15.25 | 76.25
-- NET101 | Computer Networks | 3 | 14.67 | 73.33

-- Q18. Top 5 students by average percentage
-- Ranks students by their average mark as a percentage of the maximum score.
SELECT u.first_name || ' ' || u.last_name AS student,
       st.student_number,
       COUNT(g.grade_id) AS graded_items,
       ROUND(AVG(100.0 * g.score / a.max_score), 2) AS average_percentage
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
JOIN students st    ON st.user_id = s.student_id
JOIN users u        ON u.user_id = st.user_id
GROUP BY u.user_id, u.first_name, u.last_name, st.student_number
ORDER BY average_percentage DESC, u.last_name
LIMIT 5;

-- Expected result: 5 rows
-- student | student_number | graded_items | average_percentage
-- Fatmata Sesay | STU-2026-001 | 5 | 89.93
-- Sorie Jalloh | STU-2026-006 | 3 | 86.33
-- Kadiatu Swaray | STU-2026-011 | 1 | 85.00
-- Aminata Bangura | STU-2026-003 | 5 | 82.07
-- Abdul Conteh | STU-2026-002 | 5 | 79.00

-- Q19. Submission summary for each assignment
-- COUNT, FILTER, MAX and MIN in one report. Assignments with no submissions still show with zeros.
SELECT c.course_code, a.title,
       COUNT(s.submission_id)                    AS submissions,
       COUNT(*) FILTER (WHERE s.is_late)         AS late,
       COUNT(g.grade_id)                         AS graded,
       MAX(g.score)                              AS highest_score,
       MIN(g.score)                              AS lowest_score
FROM assignments a
JOIN courses c           ON c.course_id = a.course_id
LEFT JOIN submissions s  ON s.assignment_id = a.assignment_id
LEFT JOIN grades g       ON g.submission_id = s.submission_id
GROUP BY a.assignment_id, c.course_code, a.title, a.due_date
ORDER BY a.due_date, a.title;

-- Expected result: 13 rows (first 12 shown)
-- course_code | title | submissions | late | graded | highest_score | lowest_score
-- PROG101 | Lab 1: Variables and Loops | 4 | 1 | 4 | 9.00 | 6.00
-- PROG211 | Assignment 1: Classes and Objects | 4 | 1 | 4 | 22.00 | 18.00
-- DCOMP114 | Assignment 1: ERD and Normalisation | 4 | 1 | 4 | 18.00 | 14.00
-- MATH102 | Matrix Operations Worksheet | 2 | 0 | 2 | 14.00 | 13.00
-- NET101 | Network Topology Report | 3 | 1 | 3 | 17.00 | 12.00
-- SWE201 | Requirements Document | 3 | 0 | 3 | 27.00 | 22.00
-- BUS101 | Leadership Case Study | 2 | 0 | 2 | 17.00 | 15.00
-- CYB101 | Cyber Threats in Sierra Leone | 4 | 1 | 4 | 18.00 | 13.00
-- DCOMP114 | Assignment 2: SQL Queries | 4 | 1 | 4 | 19.00 | 12.00
-- DCOMP204 | Landing Page Design | 4 | 1 | 2 | 21.00 | 19.00
-- PROG211 | Assignment 2: Inheritance and Polymorphism | 3 | 1 | 0 | NULL | NULL
-- BIS201 | Information System Proposal | 0 | 0 | 0 | NULL | NULL

-- Q20. Lecturer workload
-- Number of courses and active students for each lecturer.
SELECT u.first_name || ' ' || u.last_name AS lecturer,
       COUNT(DISTINCT c.course_id)  AS courses,
       COUNT(e.enrolment_id)        AS active_enrolments
FROM lecturers l
JOIN users u            ON u.user_id = l.user_id
LEFT JOIN courses c     ON c.lecturer_id = l.user_id
LEFT JOIN enrolments e  ON e.course_id = c.course_id AND e.status = 'active'
GROUP BY u.user_id, u.first_name, u.last_name
ORDER BY active_enrolments DESC, u.last_name;

-- Expected result: 4 rows
-- lecturer | courses | active_enrolments
-- Emmanuel Cole | 3 | 11
-- Isata Kallon | 3 | 11
-- Joseph Davies | 2 | 8
-- Hannah Thomas | 2 | 5

-- Q21. Total credit hours and courses per department
-- SUM and COUNT with GROUP BY.
SELECT d.department_name,
       COUNT(c.course_id)  AS courses,
       SUM(c.credit_hours) AS total_credit_hours
FROM departments d
LEFT JOIN courses c ON c.department_id = d.department_id
GROUP BY d.department_id, d.department_name
ORDER BY d.department_name;

-- Expected result: 3 rows
-- department_name | courses | total_credit_hours
-- Business Management | 2 | 6
-- Information Technology | 3 | 9
-- Software Engineering | 5 | 18


-- =====================================================================
-- D. Subqueries
-- =====================================================================

-- Q22. Grades above the overall average score
-- A subquery in WHERE gives the average of all grades.
SELECT u.first_name || ' ' || u.last_name AS student,
       a.title AS assignment, g.score
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
JOIN users u        ON u.user_id = s.student_id
WHERE g.score > (SELECT AVG(score) FROM grades)
ORDER BY g.score DESC, u.last_name, a.title;

-- Expected result: 16 rows (first 12 shown)
-- student | assignment | score
-- Aminata Bangura | Requirements Document | 27.00
-- Abdul Conteh | Requirements Document | 24.00
-- Mariama Koroma | Requirements Document | 22.00
-- Fatmata Sesay | Assignment 1: Classes and Objects | 22.00
-- Sorie Jalloh | Landing Page Design | 21.00
-- Mariama Koroma | Assignment 1: Classes and Objects | 21.00
-- Abdul Conteh | Assignment 1: Classes and Objects | 20.00
-- Alhaji Bah | Landing Page Design | 19.00
-- Fatmata Sesay | Assignment 2: SQL Queries | 19.00
-- Aminata Bangura | Assignment 1: Classes and Objects | 18.00
-- Sorie Jalloh | Cyber Threats in Sierra Leone | 18.00
-- Fatmata Sesay | Assignment 1: ERD and Normalisation | 18.00

-- Q23. Students whose average percentage is above the overall average
-- A subquery inside HAVING compares each student with everyone.
SELECT u.first_name || ' ' || u.last_name AS student,
       ROUND(AVG(100.0 * g.score / a.max_score), 2) AS average_percentage
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
JOIN users u        ON u.user_id = s.student_id
GROUP BY u.user_id, u.first_name, u.last_name
HAVING AVG(100.0 * g.score / a.max_score) >
       (SELECT AVG(100.0 * g2.score / a2.max_score)
        FROM grades g2
        JOIN submissions s2 ON s2.submission_id = g2.submission_id
        JOIN assignments a2 ON a2.assignment_id = s2.assignment_id)
ORDER BY average_percentage DESC, u.last_name;

-- Expected result: 4 rows
-- student | average_percentage
-- Fatmata Sesay | 89.93
-- Sorie Jalloh | 86.33
-- Kadiatu Swaray | 85.00
-- Aminata Bangura | 82.07

-- Q24. Students taking more active courses than the average
-- A subquery in a derived table works out the average number of courses.
SELECT u.first_name || ' ' || u.last_name AS student,
       COUNT(*) AS active_courses
FROM enrolments e
JOIN users u ON u.user_id = e.student_id
WHERE e.status = 'active'
GROUP BY u.user_id, u.first_name, u.last_name
HAVING COUNT(*) > (SELECT AVG(course_count)
                   FROM (SELECT COUNT(*) AS course_count
                         FROM enrolments
                         WHERE status = 'active'
                         GROUP BY student_id) AS per_student)
ORDER BY active_courses DESC, u.last_name;

-- Expected result: 9 rows
-- student | active_courses
-- Aminata Bangura | 4
-- Abdul Conteh | 4
-- Fatmata Sesay | 4
-- Alhaji Bah | 3
-- Sorie Jalloh | 3
-- Hawa Kanu | 3
-- Mariama Koroma | 3
-- Isatu Mansaray | 3
-- Kadiatu Swaray | 3

-- Q25. Students who have submitted late at least once (IN)
-- IN with a subquery.
SELECT u.first_name || ' ' || u.last_name AS student, st.student_number
FROM students st
JOIN users u ON u.user_id = st.user_id
WHERE st.user_id IN (SELECT student_id FROM submissions WHERE is_late = true)
ORDER BY u.last_name, u.first_name;

-- Expected result: 6 rows
-- student | student_number
-- Alhaji Bah | STU-2026-008
-- Aminata Bangura | STU-2026-003
-- Hawa Kanu | STU-2026-009
-- Mariama Koroma | STU-2026-005
-- Kadiatu Swaray | STU-2026-011
-- Ibrahim Turay | STU-2026-004

-- Q26. Enrolled in DCOMP114 but missing Assignment 2 (NOT EXISTS)
-- A correlated subquery checks that no matching submission exists.
SELECT u.first_name || ' ' || u.last_name AS student, st.student_number
FROM enrolments e
JOIN courses c  ON c.course_id = e.course_id
JOIN students st ON st.user_id = e.student_id
JOIN users u    ON u.user_id = st.user_id
WHERE c.course_code = 'DCOMP114'
  AND e.status = 'active'
  AND NOT EXISTS (SELECT 1
                  FROM submissions s
                  JOIN assignments a ON a.assignment_id = s.assignment_id
                  WHERE s.student_id = e.student_id
                    AND a.course_id = c.course_id
                    AND a.title = 'Assignment 2: SQL Queries')
ORDER BY u.last_name;

-- Expected result: 2 rows
-- student | student_number
-- Isatu Mansaray | STU-2026-007
-- Ibrahim Turay | STU-2026-004

-- =====================================================================
-- E. INSERT, UPDATE and DELETE
-- Run these ONE AT A TIME, in order (E1 to E9). They change the data
-- and the last steps put everything back, so the database ends as it started.
-- If you stop half way, run 02_sample_data.sql again to reset everything.
-- =====================================================================

-- E1. INSERT: enrol a student in a course
-- Adds one enrolment. The ID and the date are filled in by the defaults.
INSERT INTO enrolments (student_id, course_id, status)
SELECT u.user_id, c.course_id, 'active'
FROM users u, courses c
WHERE u.username = 'lamin.samura' AND c.course_code = 'BIS201';

-- pgAdmin shows: INSERT 0 1
-- Check it with:
SELECT u.username, c.course_code, e.status
FROM enrolments e
JOIN users u   ON u.user_id = e.student_id
JOIN courses c ON c.course_id = e.course_id
WHERE u.username = 'lamin.samura'
ORDER BY c.course_code;
-- Expected result: 2 rows
-- username | course_code | status
-- lamin.samura | BIS201 | active
-- lamin.samura | BUS101 | active

-- E2. INSERT: add a learning material
-- Adds one material to a course. The lecturer of the course is used as the uploader.
INSERT INTO materials (course_id, title, description, file_url, uploaded_by)
SELECT c.course_id, 'Week 8: Revision Notes', 'Short revision notes for the test.',
       'https://learningportal.example/files/bis201/week8-revision.pdf', c.lecturer_id
FROM courses c
WHERE c.course_code = 'BIS201';

-- pgAdmin shows: INSERT 0 1
-- Check it with:
SELECT c.course_code, m.title
FROM materials m
JOIN courses c ON c.course_id = m.course_id
WHERE c.course_code = 'BIS201'
ORDER BY m.uploaded_at;
-- Expected result: 2 rows
-- course_code | title
-- BIS201 | Week 3: Information Systems in Business
-- BIS201 | Week 8: Revision Notes

-- E3. UPDATE: change a phone number
-- Changes one column of one user.
UPDATE users
SET phone = '+23276999000'
WHERE username = 'lamin.samura';

-- pgAdmin shows: UPDATE 1
-- Check it with:
SELECT username, phone FROM users WHERE username = 'lamin.samura';
-- Expected result: 1 row
-- username | phone
-- lamin.samura | +23276999000

-- E4. UPDATE: re-mark a graded submission
-- Changes a score and feedback. The subquery finds the right submission.
UPDATE grades
SET score = 19,
    feedback = 'Re-marked after review. Good work.'
WHERE submission_id = (SELECT s.submission_id
                       FROM submissions s
                       JOIN users u        ON u.user_id = s.student_id
                       JOIN assignments a  ON a.assignment_id = s.assignment_id
                       WHERE u.username = 'aminata.bangura'
                         AND a.title = 'Assignment 1: ERD and Normalisation');

-- pgAdmin shows: UPDATE 1
-- Check it with:
SELECT u.username, a.title, g.score, g.feedback
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN users u        ON u.user_id = s.student_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
WHERE u.username = 'aminata.bangura' AND a.title = 'Assignment 1: ERD and Normalisation';
-- Expected result: 1 row
-- username | title | score | feedback
-- aminata.bangura | Assignment 1: ERD and Normalisation | 19.00 | Re-marked after review. Good work.

-- E5. UPDATE: mark an enrolment as dropped
-- Uses the status column instead of deleting history.
UPDATE enrolments
SET status = 'dropped'
WHERE student_id = (SELECT user_id FROM users WHERE username = 'lamin.samura')
  AND course_id  = (SELECT course_id FROM courses WHERE course_code = 'BIS201');

-- pgAdmin shows: UPDATE 1
-- Check it with:
SELECT u.username, c.course_code, e.status
FROM enrolments e
JOIN users u   ON u.user_id = e.student_id
JOIN courses c ON c.course_id = e.course_id
WHERE u.username = 'lamin.samura'
ORDER BY c.course_code;
-- Expected result: 2 rows
-- username | course_code | status
-- lamin.samura | BIS201 | dropped
-- lamin.samura | BUS101 | active

-- E6. DELETE: remove the enrolment that was added
-- Deletes one row. Nothing refers to enrolments, so the delete is allowed.
DELETE FROM enrolments
WHERE student_id = (SELECT user_id FROM users WHERE username = 'lamin.samura')
  AND course_id  = (SELECT course_id FROM courses WHERE course_code = 'BIS201');

-- pgAdmin shows: DELETE 1
-- Check it with:
SELECT u.username, c.course_code, e.status
FROM enrolments e
JOIN users u   ON u.user_id = e.student_id
JOIN courses c ON c.course_id = e.course_id
WHERE u.username = 'lamin.samura'
ORDER BY c.course_code;
-- Expected result: 1 row
-- username | course_code | status
-- lamin.samura | BUS101 | active

-- E7. DELETE: remove the material that was added
-- Deletes one row by title and course.
DELETE FROM materials
WHERE title = 'Week 8: Revision Notes'
  AND course_id = (SELECT course_id FROM courses WHERE course_code = 'BIS201');

-- pgAdmin shows: DELETE 1
-- Check it with:
SELECT c.course_code, m.title
FROM materials m
JOIN courses c ON c.course_id = m.course_id
WHERE c.course_code = 'BIS201'
ORDER BY m.uploaded_at;
-- Expected result: 1 row
-- course_code | title
-- BIS201 | Week 3: Information Systems in Business

-- E8. UNDO: put the phone number back
-- Restores the original value so the sample data is as it was.
UPDATE users
SET phone = '+23276528190'
WHERE username = 'lamin.samura';

-- pgAdmin shows: UPDATE 1
-- Check it with:
SELECT username, phone FROM users WHERE username = 'lamin.samura';
-- Expected result: 1 row
-- username | phone
-- lamin.samura | +23276528190

-- E9. UNDO: put the original grade back
-- Restores the original score and feedback.
UPDATE grades
SET score = 14,
    feedback = 'Fair attempt, but the 2NF step needs more explanation.'
WHERE submission_id = (SELECT s.submission_id
                       FROM submissions s
                       JOIN users u        ON u.user_id = s.student_id
                       JOIN assignments a  ON a.assignment_id = s.assignment_id
                       WHERE u.username = 'aminata.bangura'
                         AND a.title = 'Assignment 1: ERD and Normalisation');

-- pgAdmin shows: UPDATE 1
-- Check it with:
SELECT u.username, a.title, g.score, g.feedback
FROM grades g
JOIN submissions s  ON s.submission_id = g.submission_id
JOIN users u        ON u.user_id = s.student_id
JOIN assignments a  ON a.assignment_id = s.assignment_id
WHERE u.username = 'aminata.bangura' AND a.title = 'Assignment 1: ERD and Normalisation';
-- Expected result: 1 row
-- username | title | score | feedback
-- aminata.bangura | Assignment 1: ERD and Normalisation | 14.00 | Fair attempt, but the 2NF step needs more explanation.

-- E10. A delete that is blocked (do not remove the comment markers unless you want to show the error)
-- DCOMP114 still has enrolments and assignments, so ON DELETE RESTRICT stops this delete.
-- This is how the database protects history.
-- DELETE FROM courses WHERE course_code = 'DCOMP114';
-- Expected error: update or delete on table "courses" violates foreign key
-- constraint "fk_enrolments_course" on table "enrolments"

-- E11. Final check: the counts should be the same as before Section E
SELECT 'enrolments' AS table_name, COUNT(*) AS total_rows FROM enrolments
UNION ALL SELECT 'materials', COUNT(*) FROM materials
UNION ALL SELECT 'grades', COUNT(*) FROM grades
UNION ALL SELECT 'users', COUNT(*) FROM users;
-- Expected result: 4 rows
-- table_name | total_rows
-- enrolments | 36
-- materials | 14
-- grades | 32
-- users | 18
