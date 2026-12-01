-- =====================================================================
-- File    : 02_sample_data.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Fill the tables with realistic sample data
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02 (run 01 first, it creates the tables)
--
-- Notes
--   * All names and phone numbers are made up for testing.
--   * Demo passwords (stored as bcrypt hashes, never as plain text):
--         students  -> Student@123
--         lecturers -> Lecturer@123
--         admins    -> Admin@123
--   * Rows are linked by username, course code or title instead of fixed
--     ID numbers, so the script does not depend on the serial counters.
--   * audit_logs is left empty. Triggers will fill it in Phase 4.
-- =====================================================================

-- Empty the tables and restart the ID counters, so this file can be re-run.
TRUNCATE TABLE audit_logs, grades, submissions, assignments, materials,
               enrolments, courses, admins, lecturers, students, users,
               departments
RESTART IDENTITY CASCADE;


-- ---------------------------------------------------------------------
-- 1. departments (3 rows)
-- ---------------------------------------------------------------------
INSERT INTO departments (department_name) VALUES
    ('Software Engineering'),
    ('Information Technology'),
    ('Business Management');


-- ---------------------------------------------------------------------
-- 2. users (18 rows: 2 admins, 4 lecturers, 12 students)
--    crypt() + gen_salt('bf') from pgcrypto creates the password hash.
-- ---------------------------------------------------------------------
INSERT INTO users (username, email, password_hash, first_name, last_name, phone, role) VALUES
    -- admins
    ('mabinty.jalloh',  'mabinty.jalloh@portal.edu.sl',  crypt('Admin@123',    gen_salt('bf')), 'Mabinty',  'Jalloh',    '+23230115577', 'admin'),
    ('ahmed.barrie',    'ahmed.barrie@portal.edu.sl',    crypt('Admin@123',    gen_salt('bf')), 'Ahmed',    'Barrie',    '+23299004821', 'admin'),
    -- lecturers
    ('joseph.davies',   'joseph.davies@portal.edu.sl',   crypt('Lecturer@123', gen_salt('bf')), 'Joseph',   'Davies',    '+23276210045', 'lecturer'),
    ('isata.kallon',    'isata.kallon@portal.edu.sl',    crypt('Lecturer@123', gen_salt('bf')), 'Isata',    'Kallon',    '+23277834512', 'lecturer'),
    ('emmanuel.cole',   'emmanuel.cole@portal.edu.sl',   crypt('Lecturer@123', gen_salt('bf')), 'Emmanuel', 'Cole',      '+23278456019', 'lecturer'),
    ('hannah.thomas',   'hannah.thomas@portal.edu.sl',   crypt('Lecturer@123', gen_salt('bf')), 'Hannah',   'Thomas',    '+23288730264', 'lecturer'),
    -- students
    ('fatmata.sesay',   'fatmata.sesay@portal.edu.sl',   crypt('Student@123',  gen_salt('bf')), 'Fatmata',  'Sesay',     '+23276301122', 'student'),
    ('abdul.conteh',    'abdul.conteh@portal.edu.sl',    crypt('Student@123',  gen_salt('bf')), 'Abdul',    'Conteh',    '+23277455210', 'student'),
    ('aminata.bangura', 'aminata.bangura@portal.edu.sl', crypt('Student@123',  gen_salt('bf')), 'Aminata',  'Bangura',   '+23278120934', 'student'),
    ('ibrahim.turay',   'ibrahim.turay@portal.edu.sl',   crypt('Student@123',  gen_salt('bf')), 'Ibrahim',  'Turay',     '+23276884471', 'student'),
    ('mariama.koroma',  'mariama.koroma@portal.edu.sl',  crypt('Student@123',  gen_salt('bf')), 'Mariama',  'Koroma',    '+23288512367', 'student'),
    ('sorie.jalloh',    'sorie.jalloh@portal.edu.sl',    crypt('Student@123',  gen_salt('bf')), 'Sorie',    'Jalloh',    '+23230667845', 'student'),
    ('isatu.mansaray',  'isatu.mansaray@portal.edu.sl',  crypt('Student@123',  gen_salt('bf')), 'Isatu',    'Mansaray',  '+23279203318', 'student'),
    ('alhaji.bah',      'alhaji.bah@portal.edu.sl',      crypt('Student@123',  gen_salt('bf')), 'Alhaji',   'Bah',       '+23277918604', 'student'),
    ('hawa.kanu',       'hawa.kanu@portal.edu.sl',       crypt('Student@123',  gen_salt('bf')), 'Hawa',     'Kanu',      '+23233472091', 'student'),
    ('musa.fofanah',    'musa.fofanah@portal.edu.sl',    crypt('Student@123',  gen_salt('bf')), 'Musa',     'Fofanah',   '+23299350726', 'student'),
    ('kadiatu.swaray',  'kadiatu.swaray@portal.edu.sl',  crypt('Student@123',  gen_salt('bf')), 'Kadiatu',  'Swaray',    '+23288149053', 'student'),
    ('lamin.samura',    'lamin.samura@portal.edu.sl',    crypt('Student@123',  gen_salt('bf')), 'Lamin',    'Samura',    '+23276528190', 'student');


-- ---------------------------------------------------------------------
-- 3. admins (2 rows)
-- ---------------------------------------------------------------------
INSERT INTO admins (user_id, job_title)
SELECT u.user_id, v.job_title
FROM (VALUES
        ('mabinty.jalloh', 'System Administrator'),
        ('ahmed.barrie',   'Academic Records Officer')
     ) AS v (username, job_title)
JOIN users u ON u.username = v.username;


-- ---------------------------------------------------------------------
-- 4. lecturers (4 rows)
-- ---------------------------------------------------------------------
INSERT INTO lecturers (user_id, staff_number, department_id, specialisation)
SELECT u.user_id, v.staff_number, d.department_id, v.specialisation
FROM (VALUES
        ('joseph.davies', 'STF-001', 'Software Engineering',   'Programming and software design'),
        ('isata.kallon',  'STF-002', 'Software Engineering',   'Databases and mathematics'),
        ('emmanuel.cole', 'STF-003', 'Information Technology', 'Networks, security and web'),
        ('hannah.thomas', 'STF-004', 'Business Management',    'Management and information systems')
     ) AS v (username, staff_number, dept_name, specialisation)
JOIN users u       ON u.username = v.username
JOIN departments d ON d.department_name = v.dept_name;


-- ---------------------------------------------------------------------
-- 5. students (12 rows)
-- ---------------------------------------------------------------------
INSERT INTO students (user_id, student_number, department_id, year_of_study)
SELECT u.user_id, v.student_number, d.department_id, v.year_of_study
FROM (VALUES
        ('fatmata.sesay',   'STU-2026-001', 'Software Engineering',   2),
        ('abdul.conteh',    'STU-2026-002', 'Software Engineering',   2),
        ('aminata.bangura', 'STU-2026-003', 'Software Engineering',   2),
        ('ibrahim.turay',   'STU-2026-004', 'Software Engineering',   1),
        ('mariama.koroma',  'STU-2026-005', 'Software Engineering',   3),
        ('sorie.jalloh',    'STU-2026-006', 'Information Technology', 2),
        ('isatu.mansaray',  'STU-2026-007', 'Information Technology', 1),
        ('alhaji.bah',      'STU-2026-008', 'Information Technology', 3),
        ('hawa.kanu',       'STU-2026-009', 'Information Technology', 2),
        ('musa.fofanah',    'STU-2026-010', 'Business Management',    1),
        ('kadiatu.swaray',  'STU-2026-011', 'Business Management',    2),
        ('lamin.samura',    'STU-2026-012', 'Business Management',    1)
     ) AS v (username, student_number, dept_name, year_of_study)
JOIN users u       ON u.username = v.username
JOIN departments d ON d.department_name = v.dept_name;


-- ---------------------------------------------------------------------
-- 6. courses (10 rows, one lecturer each)
-- ---------------------------------------------------------------------
INSERT INTO courses (course_code, title, credit_hours, department_id, lecturer_id)
SELECT v.course_code, v.title, v.credit_hours, d.department_id, l.user_id
FROM (VALUES
        ('PROG101',  'Programming Fundamentals',          4, 'Software Engineering',   'joseph.davies'),
        ('PROG211',  'Object-Oriented Programming 1',     4, 'Software Engineering',   'joseph.davies'),
        ('DCOMP114', 'Database Systems',                  4, 'Software Engineering',   'isata.kallon'),
        ('SWE201',   'Software Engineering Principles',   3, 'Software Engineering',   'isata.kallon'),
        ('MATH102',  'Computerized Mathematics',          3, 'Software Engineering',   'isata.kallon'),
        ('NET101',   'Computer Networks',                 3, 'Information Technology', 'emmanuel.cole'),
        ('CYB101',   'Introduction to Cybersecurity',     3, 'Information Technology', 'emmanuel.cole'),
        ('DCOMP204', 'Web Design',                        3, 'Information Technology', 'emmanuel.cole'),
        ('BUS101',   'Principles of Management',          3, 'Business Management',    'hannah.thomas'),
        ('BIS201',   'Business Information Systems',      3, 'Business Management',    'hannah.thomas')
     ) AS v (course_code, title, credit_hours, dept_name, lecturer_username)
JOIN departments d ON d.department_name = v.dept_name
JOIN users l       ON l.username = v.lecturer_username;


-- ---------------------------------------------------------------------
-- 7. enrolments (36 rows)
--    ibrahim.turay dropped MATH102, so he has no submissions for it.
-- ---------------------------------------------------------------------
INSERT INTO enrolments (student_id, course_id, enrolled_on, status)
SELECT u.user_id, c.course_id, v.enrolled_on, v.status
FROM (VALUES
        ('fatmata.sesay',   'PROG101',  DATE '2026-09-21', 'active'),
        ('fatmata.sesay',   'PROG211',  DATE '2026-09-21', 'active'),
        ('fatmata.sesay',   'DCOMP114', DATE '2026-09-21', 'active'),
        ('fatmata.sesay',   'MATH102',  DATE '2026-09-21', 'active'),

        ('abdul.conteh',    'PROG101',  DATE '2026-09-21', 'active'),
        ('abdul.conteh',    'PROG211',  DATE '2026-09-21', 'active'),
        ('abdul.conteh',    'DCOMP114', DATE '2026-09-21', 'active'),
        ('abdul.conteh',    'SWE201',   DATE '2026-09-22', 'active'),

        ('aminata.bangura', 'PROG211',  DATE '2026-09-21', 'active'),
        ('aminata.bangura', 'DCOMP114', DATE '2026-09-21', 'active'),
        ('aminata.bangura', 'SWE201',   DATE '2026-09-22', 'active'),
        ('aminata.bangura', 'MATH102',  DATE '2026-09-22', 'active'),

        ('ibrahim.turay',   'PROG101',  DATE '2026-09-21', 'active'),
        ('ibrahim.turay',   'DCOMP114', DATE '2026-09-21', 'active'),
        ('ibrahim.turay',   'MATH102',  DATE '2026-09-23', 'dropped'),

        ('mariama.koroma',  'PROG211',  DATE '2026-09-21', 'active'),
        ('mariama.koroma',  'DCOMP114', DATE '2026-09-21', 'active'),
        ('mariama.koroma',  'SWE201',   DATE '2026-09-22', 'active'),

        ('sorie.jalloh',    'NET101',   DATE '2026-09-21', 'active'),
        ('sorie.jalloh',    'CYB101',   DATE '2026-09-21', 'active'),
        ('sorie.jalloh',    'DCOMP204', DATE '2026-09-22', 'active'),

        ('isatu.mansaray',  'NET101',   DATE '2026-09-21', 'active'),
        ('isatu.mansaray',  'CYB101',   DATE '2026-09-21', 'active'),
        ('isatu.mansaray',  'DCOMP114', DATE '2026-09-23', 'active'),

        ('alhaji.bah',      'NET101',   DATE '2026-09-21', 'active'),
        ('alhaji.bah',      'CYB101',   DATE '2026-09-21', 'active'),
        ('alhaji.bah',      'DCOMP204', DATE '2026-09-22', 'active'),

        ('hawa.kanu',       'CYB101',   DATE '2026-09-21', 'active'),
        ('hawa.kanu',       'DCOMP204', DATE '2026-09-22', 'active'),
        ('hawa.kanu',       'PROG101',  DATE '2026-09-23', 'active'),

        ('musa.fofanah',    'BUS101',   DATE '2026-09-21', 'active'),
        ('musa.fofanah',    'BIS201',   DATE '2026-09-21', 'active'),

        ('kadiatu.swaray',  'BUS101',   DATE '2026-09-21', 'active'),
        ('kadiatu.swaray',  'BIS201',   DATE '2026-09-21', 'active'),
        ('kadiatu.swaray',  'DCOMP204', DATE '2026-09-23', 'active'),

        ('lamin.samura',    'BUS101',   DATE '2026-09-24', 'active')
     ) AS v (username, course_code, enrolled_on, status)
JOIN users u   ON u.username = v.username
JOIN courses c ON c.course_code = v.course_code;


-- ---------------------------------------------------------------------
-- 8. materials (14 rows, uploaded by the lecturer of the course)
-- ---------------------------------------------------------------------
INSERT INTO materials (course_id, title, description, file_url, uploaded_by, uploaded_at)
SELECT c.course_id, v.title, v.description, v.file_url, c.lecturer_id, v.uploaded_at
FROM (VALUES
        ('PROG101',  'Week 1: Introduction to Python',        'Setting up Python and writing the first program.',        'https://learningportal.example/files/prog101/week1-intro-python.pdf',         TIMESTAMP '2026-09-22 09:00'),
        ('PROG101',  'Week 3: Loops and Functions',           'Notes and practice questions on loops and functions.',    'https://learningportal.example/files/prog101/week3-loops-functions.pdf',      TIMESTAMP '2026-10-06 10:30'),
        ('PROG211',  'Lecture 1: Classes and Objects',        'Slides on classes, objects and methods.',                 'https://learningportal.example/files/prog211/lecture1-classes-objects.pdf',   TIMESTAMP '2026-09-23 11:00'),
        ('PROG211',  'Lecture 4: Inheritance and Polymorphism','Examples of single and multiple inheritance.',          'https://learningportal.example/files/prog211/lecture4-inheritance.pdf',       TIMESTAMP '2026-10-14 08:45'),
        ('DCOMP114', 'Week 2: Relational Model and Keys',     'Tables, primary keys and foreign keys explained.',        'https://learningportal.example/files/dcomp114/week2-relational-model.pdf',    TIMESTAMP '2026-09-30 09:15'),
        ('DCOMP114', 'Week 4: Normalisation Notes',           'Worked examples from 1NF to 3NF.',                        'https://learningportal.example/files/dcomp114/week4-normalisation.pdf',       TIMESTAMP '2026-10-14 14:00'),
        ('DCOMP114', 'Week 6: SQL Joins Practice Sheet',      'Practice questions on INNER and LEFT joins.',             'https://learningportal.example/files/dcomp114/week6-sql-joins.pdf',           TIMESTAMP '2026-10-28 10:00'),
        ('SWE201',   'Week 1: Software Development Life Cycle','Overview of the main development models.',              'https://learningportal.example/files/swe201/week1-sdlc.pdf',                  TIMESTAMP '2026-09-23 13:30'),
        ('MATH102',  'Week 2: Matrices with Python',          'Matrix operations done with Python code.',                'https://learningportal.example/files/math102/week2-matrices.pdf',             TIMESTAMP '2026-10-01 12:00'),
        ('NET101',   'Week 1: Network Types and Topologies',  'LAN, WAN and the common network topologies.',             'https://learningportal.example/files/net101/week1-topologies.pdf',            TIMESTAMP '2026-09-22 15:00'),
        ('CYB101',   'Week 3: Common Cyber Threats',          'Phishing, malware and other common threats.',             'https://learningportal.example/files/cyb101/week3-cyber-threats.pdf',         TIMESTAMP '2026-10-08 09:30'),
        ('DCOMP204', 'Week 2: HTML and CSS Basics',           'Page structure, styling and layout basics.',              'https://learningportal.example/files/dcomp204/week2-html-css.pdf',            TIMESTAMP '2026-09-30 11:45'),
        ('BUS101',   'Week 2: Leadership Styles',             'Different leadership styles with short examples.',        'https://learningportal.example/files/bus101/week2-leadership.pdf',            TIMESTAMP '2026-10-01 10:15'),
        ('BIS201',   'Week 3: Information Systems in Business','How businesses use information systems.',               'https://learningportal.example/files/bis201/week3-info-systems.pdf',          TIMESTAMP '2026-10-08 13:00')
     ) AS v (course_code, title, description, file_url, uploaded_at)
JOIN courses c ON c.course_code = v.course_code;


-- ---------------------------------------------------------------------
-- 9. assignments (13 rows)
--    The last assignment of DCOMP114 and BIS201 are still open (due in December).
-- ---------------------------------------------------------------------
INSERT INTO assignments (course_id, title, description, due_date, max_score)
SELECT c.course_id, v.title, v.description, v.due_date, v.max_score
FROM (VALUES
        ('DCOMP114', 'Assignment 1: ERD and Normalisation',     'Draw an ERD and normalise a sample data sheet to 3NF.',   TIMESTAMP '2026-10-16 17:00', 20),
        ('DCOMP114', 'Assignment 2: SQL Queries',               'Write queries using joins, grouping and subqueries.',     TIMESTAMP '2026-11-13 17:00', 20),
        ('DCOMP114', 'Assignment 3: Triggers and Procedures',   'Create one trigger and one stored procedure.',            TIMESTAMP '2026-12-18 17:00', 20),
        ('PROG211',  'Assignment 1: Classes and Objects',       'Build four classes with attributes and methods.',         TIMESTAMP '2026-10-09 17:00', 25),
        ('PROG211',  'Assignment 2: Inheritance and Polymorphism','Add inheritance and an abstract base class.',           TIMESTAMP '2026-11-20 17:00', 25),
        ('PROG101',  'Lab 1: Variables and Loops',              'Short lab on variables, loops and conditions.',           TIMESTAMP '2026-10-02 17:00', 10),
        ('SWE201',   'Requirements Document',                   'Write a requirements document for a small system.',       TIMESTAMP '2026-10-30 17:00', 30),
        ('MATH102',  'Matrix Operations Worksheet',             'Solve matrix problems with Python.',                      TIMESTAMP '2026-10-23 17:00', 15),
        ('NET101',   'Network Topology Report',                 'Compare three network topologies.',                       TIMESTAMP '2026-10-28 17:00', 20),
        ('CYB101',   'Cyber Threats in Sierra Leone',           'Short write-up on a cyber threat affecting Sierra Leone.',TIMESTAMP '2026-11-06 17:00', 20),
        ('DCOMP204', 'Landing Page Design',                     'Design a responsive landing page.',                       TIMESTAMP '2026-11-18 17:00', 25),
        ('BUS101',   'Leadership Case Study',                   'Analyse a leadership case study.',                        TIMESTAMP '2026-11-05 17:00', 20),
        ('BIS201',   'Information System Proposal',             'Propose an information system for a small business.',     TIMESTAMP '2026-12-11 17:00', 30)
     ) AS v (course_code, title, description, due_date, max_score)
JOIN courses c ON c.course_code = v.course_code;


-- ---------------------------------------------------------------------
-- 10. submissions (37 rows)
--     is_late is worked out by comparing submitted_at with the due date.
--     Every student here is enrolled (and active) in the course.
-- ---------------------------------------------------------------------
INSERT INTO submissions (assignment_id, student_id, answer_text, submitted_at, is_late)
SELECT a.assignment_id,
       u.user_id,
       'Answer submitted for: ' || a.title,
       v.submitted_at,
       v.submitted_at > a.due_date
FROM (VALUES
        -- DCOMP114 Assignment 1 (mariama.koroma did not submit)
        ('fatmata.sesay',   'Assignment 1: ERD and Normalisation', TIMESTAMP '2026-10-15 14:20'),
        ('abdul.conteh',    'Assignment 1: ERD and Normalisation', TIMESTAMP '2026-10-16 16:45'),
        ('aminata.bangura', 'Assignment 1: ERD and Normalisation', TIMESTAMP '2026-10-16 18:30'),
        ('ibrahim.turay',   'Assignment 1: ERD and Normalisation', TIMESTAMP '2026-10-14 09:10'),
        -- DCOMP114 Assignment 2 (ibrahim.turay did not submit)
        ('fatmata.sesay',   'Assignment 2: SQL Queries', TIMESTAMP '2026-11-12 20:15'),
        ('abdul.conteh',    'Assignment 2: SQL Queries', TIMESTAMP '2026-11-13 11:00'),
        ('aminata.bangura', 'Assignment 2: SQL Queries', TIMESTAMP '2026-11-13 16:20'),
        ('mariama.koroma',  'Assignment 2: SQL Queries', TIMESTAMP '2026-11-14 08:05'),
        -- PROG211 Assignment 1
        ('fatmata.sesay',   'Assignment 1: Classes and Objects', TIMESTAMP '2026-10-08 19:40'),
        ('abdul.conteh',    'Assignment 1: Classes and Objects', TIMESTAMP '2026-10-09 15:30'),
        ('aminata.bangura', 'Assignment 1: Classes and Objects', TIMESTAMP '2026-10-09 17:50'),
        ('mariama.koroma',  'Assignment 1: Classes and Objects', TIMESTAMP '2026-10-07 13:00'),
        -- PROG211 Assignment 2 (not graded yet)
        ('fatmata.sesay',   'Assignment 2: Inheritance and Polymorphism', TIMESTAMP '2026-11-19 21:00'),
        ('abdul.conteh',    'Assignment 2: Inheritance and Polymorphism', TIMESTAMP '2026-11-20 16:10'),
        ('aminata.bangura', 'Assignment 2: Inheritance and Polymorphism', TIMESTAMP '2026-11-21 09:30'),
        -- PROG101 Lab 1
        ('fatmata.sesay',   'Lab 1: Variables and Loops', TIMESTAMP '2026-10-01 10:30'),
        ('abdul.conteh',    'Lab 1: Variables and Loops', TIMESTAMP '2026-10-02 12:00'),
        ('ibrahim.turay',   'Lab 1: Variables and Loops', TIMESTAMP '2026-10-02 17:20'),
        ('hawa.kanu',       'Lab 1: Variables and Loops', TIMESTAMP '2026-10-01 15:45'),
        -- SWE201 Requirements Document
        ('abdul.conteh',    'Requirements Document', TIMESTAMP '2026-10-29 18:00'),
        ('aminata.bangura', 'Requirements Document', TIMESTAMP '2026-10-30 14:30'),
        ('mariama.koroma',  'Requirements Document', TIMESTAMP '2026-10-30 16:55'),
        -- MATH102 Matrix Operations Worksheet
        ('fatmata.sesay',   'Matrix Operations Worksheet', TIMESTAMP '2026-10-22 16:00'),
        ('aminata.bangura', 'Matrix Operations Worksheet', TIMESTAMP '2026-10-23 10:20'),
        -- NET101 Network Topology Report
        ('sorie.jalloh',    'Network Topology Report', TIMESTAMP '2026-10-27 12:30'),
        ('isatu.mansaray',  'Network Topology Report', TIMESTAMP '2026-10-28 09:15'),
        ('alhaji.bah',      'Network Topology Report', TIMESTAMP '2026-10-29 08:00'),
        -- CYB101 Cyber Threats in Sierra Leone
        ('sorie.jalloh',    'Cyber Threats in Sierra Leone', TIMESTAMP '2026-11-05 14:00'),
        ('isatu.mansaray',  'Cyber Threats in Sierra Leone', TIMESTAMP '2026-11-06 15:10'),
        ('alhaji.bah',      'Cyber Threats in Sierra Leone', TIMESTAMP '2026-11-06 16:30'),
        ('hawa.kanu',       'Cyber Threats in Sierra Leone', TIMESTAMP '2026-11-07 10:00'),
        -- DCOMP204 Landing Page Design (hawa.kanu and kadiatu.swaray not graded yet)
        ('sorie.jalloh',    'Landing Page Design', TIMESTAMP '2026-11-17 17:20'),
        ('alhaji.bah',      'Landing Page Design', TIMESTAMP '2026-11-18 12:00'),
        ('hawa.kanu',       'Landing Page Design', TIMESTAMP '2026-11-18 16:40'),
        ('kadiatu.swaray',  'Landing Page Design', TIMESTAMP '2026-11-19 09:00'),
        -- BUS101 Leadership Case Study (lamin.samura did not submit)
        ('musa.fofanah',    'Leadership Case Study', TIMESTAMP '2026-11-04 13:20'),
        ('kadiatu.swaray',  'Leadership Case Study', TIMESTAMP '2026-11-05 15:00')
     ) AS v (username, assignment_title, submitted_at)
JOIN users u       ON u.username = v.username
JOIN assignments a ON a.title = v.assignment_title;


-- ---------------------------------------------------------------------
-- 11. grades (32 rows)
--     graded_by is the lecturer of the course, graded_at is 5 days after
--     the due date. Five submissions are left ungraded on purpose
--     (PROG211 Assignment 2 and two Landing Page submissions) so the
--     "pending submissions" view has something to show.
-- ---------------------------------------------------------------------
INSERT INTO grades (submission_id, score, feedback, graded_by, graded_at)
SELECT s.submission_id,
       v.score,
       v.feedback,
       c.lecturer_id,
       a.due_date + INTERVAL '5 days'
FROM (VALUES
        -- DCOMP114 Assignment 1 (out of 20)
        ('fatmata.sesay',   'Assignment 1: ERD and Normalisation', 18,   'Very clear ERD. Normalisation steps are correct.'),
        ('abdul.conteh',    'Assignment 1: ERD and Normalisation', 16,   'Good work. One foreign key is missing in the ERD.'),
        ('aminata.bangura', 'Assignment 1: ERD and Normalisation', 14,   'Fair attempt, but the 2NF step needs more explanation.'),
        ('ibrahim.turay',   'Assignment 1: ERD and Normalisation', 17,   'Neat work and correct 3NF tables.'),
        -- DCOMP114 Assignment 2 (out of 20)
        ('fatmata.sesay',   'Assignment 2: SQL Queries', 19,   'All queries work. Good use of joins.'),
        ('abdul.conteh',    'Assignment 2: SQL Queries', 15,   'Queries work, but the subquery question is incomplete.'),
        ('aminata.bangura', 'Assignment 2: SQL Queries', 17,   'Good grouping queries. Add comments next time.'),
        ('mariama.koroma',  'Assignment 2: SQL Queries', 12,   'Late submission. Two queries return wrong results.'),
        -- PROG211 Assignment 1 (out of 25)
        ('fatmata.sesay',   'Assignment 1: Classes and Objects', 22,   'Well designed classes and clean methods.'),
        ('abdul.conteh',    'Assignment 1: Classes and Objects', 20,   'Good. Use private attributes for the password.'),
        ('aminata.bangura', 'Assignment 1: Classes and Objects', 18,   'Late submission. Classes work but need more methods.'),
        ('mariama.koroma',  'Assignment 1: Classes and Objects', 21,   'Good structure and clear naming.'),
        -- PROG101 Lab 1 (out of 10)
        ('fatmata.sesay',   'Lab 1: Variables and Loops', 9,    'Excellent lab.'),
        ('abdul.conteh',    'Lab 1: Variables and Loops', 8,    'Good, one loop condition is wrong.'),
        ('ibrahim.turay',   'Lab 1: Variables and Loops', 6,    'Late submission. Check the loop questions again.'),
        ('hawa.kanu',       'Lab 1: Variables and Loops', 9,    'Very good work.'),
        -- SWE201 Requirements Document (out of 30)
        ('abdul.conteh',    'Requirements Document', 24,   'Clear functional requirements. Non-functional part is short.'),
        ('aminata.bangura', 'Requirements Document', 27,   'Very well organised document.'),
        ('mariama.koroma',  'Requirements Document', 22,   'Good start. Add more user stories.'),
        -- MATH102 Matrix Operations Worksheet (out of 15)
        ('fatmata.sesay',   'Matrix Operations Worksheet', 13,   'Correct answers. Show more working.'),
        ('aminata.bangura', 'Matrix Operations Worksheet', 14,   'Very good.'),
        -- NET101 Network Topology Report (out of 20)
        ('sorie.jalloh',    'Network Topology Report', 17,   'Good comparison of the three topologies.'),
        ('isatu.mansaray',  'Network Topology Report', 15,   'Good, but add diagrams.'),
        ('alhaji.bah',      'Network Topology Report', 12,   'Late submission. The report is too short.'),
        -- CYB101 Cyber Threats in Sierra Leone (out of 20)
        ('sorie.jalloh',    'Cyber Threats in Sierra Leone', 18,   'Strong local examples.'),
        ('isatu.mansaray',  'Cyber Threats in Sierra Leone', 16,   'Good write-up. References are missing.'),
        ('alhaji.bah',      'Cyber Threats in Sierra Leone', 14,   'Fair. Explain the impact in more detail.'),
        ('hawa.kanu',       'Cyber Threats in Sierra Leone', 13,   'Late submission. Content is acceptable.'),
        -- DCOMP204 Landing Page Design (out of 25) - only two graded so far
        ('sorie.jalloh',    'Landing Page Design', 21,   'Clean and responsive design.'),
        ('alhaji.bah',      'Landing Page Design', 19,   'Good layout. Improve the colour contrast.'),
        -- BUS101 Leadership Case Study (out of 20)
        ('musa.fofanah',    'Leadership Case Study', 15,   'Good points. Link them to the case more.'),
        ('kadiatu.swaray',  'Leadership Case Study', 17,   'Well argued analysis.')
     ) AS v (username, assignment_title, score, feedback)
JOIN users u        ON u.username = v.username
JOIN assignments a  ON a.title = v.assignment_title
JOIN submissions s  ON s.assignment_id = a.assignment_id AND s.student_id = u.user_id
JOIN courses c      ON c.course_id = a.course_id;


-- ---------------------------------------------------------------------
-- Checks: row counts for every table
-- Expected: departments 3, users 18, admins 2, lecturers 4, students 12,
--           courses 10, enrolments 36, materials 14, assignments 13,
--           submissions 37, grades 32, audit_logs 0
-- ---------------------------------------------------------------------
SELECT 'departments' AS table_name, COUNT(*) AS total_rows FROM departments
UNION ALL SELECT 'users',        COUNT(*) FROM users
UNION ALL SELECT 'admins',       COUNT(*) FROM admins
UNION ALL SELECT 'lecturers',    COUNT(*) FROM lecturers
UNION ALL SELECT 'students',     COUNT(*) FROM students
UNION ALL SELECT 'courses',      COUNT(*) FROM courses
UNION ALL SELECT 'enrolments',   COUNT(*) FROM enrolments
UNION ALL SELECT 'materials',    COUNT(*) FROM materials
UNION ALL SELECT 'assignments',  COUNT(*) FROM assignments
UNION ALL SELECT 'submissions',  COUNT(*) FROM submissions
UNION ALL SELECT 'grades',       COUNT(*) FROM grades
UNION ALL SELECT 'audit_logs',   COUNT(*) FROM audit_logs;

-- Check that the password hashing works (should return true for the demo password)
SELECT username, password_hash = crypt('Student@123', password_hash) AS password_ok
FROM users
WHERE username = 'fatmata.sesay';
