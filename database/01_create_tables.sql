-- =====================================================================
-- File    : 01_create_tables.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Create all tables, primary keys, foreign keys and constraints
-- Run on  : PostgreSQL 18, connected to learning_portal_db
-- Run order: 00 -> 01 -> 02
--
-- Naming rules used in this script
--   * table names are plural snake_case (students, courses ...)
--   * each primary key is <singular>_id (course_id)
--   * students, lecturers and admins use user_id as primary key AND foreign key
--   * constraint names start with pk_, fk_, uq_ or chk_
-- =====================================================================

-- pgcrypto is needed to hash passwords (crypt and gen_salt functions)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Drop the tables first (child tables before parent tables) so this
-- script can be run again without errors.
DROP TABLE IF EXISTS audit_logs   CASCADE;
DROP TABLE IF EXISTS grades       CASCADE;
DROP TABLE IF EXISTS submissions  CASCADE;
DROP TABLE IF EXISTS assignments  CASCADE;
DROP TABLE IF EXISTS materials    CASCADE;
DROP TABLE IF EXISTS enrolments   CASCADE;
DROP TABLE IF EXISTS courses      CASCADE;
DROP TABLE IF EXISTS admins       CASCADE;
DROP TABLE IF EXISTS lecturers    CASCADE;
DROP TABLE IF EXISTS students     CASCADE;
DROP TABLE IF EXISTS users        CASCADE;
DROP TABLE IF EXISTS departments  CASCADE;


-- ---------------------------------------------------------------------
-- 1. departments : groups students, lecturers and courses
-- ---------------------------------------------------------------------
CREATE TABLE departments (
    department_id    SERIAL,
    department_name  VARCHAR(100) NOT NULL,
    created_at       TIMESTAMP    NOT NULL DEFAULT now(),
    CONSTRAINT pk_departments      PRIMARY KEY (department_id),
    CONSTRAINT uq_departments_name UNIQUE (department_name)
);


-- ---------------------------------------------------------------------
-- 2. users : login details for every person (student, lecturer or admin)
--    Passwords are stored as hashes only (see 02_sample_data.sql)
-- ---------------------------------------------------------------------
CREATE TABLE users (
    user_id        SERIAL,
    username       VARCHAR(50)  NOT NULL,
    email          VARCHAR(100) NOT NULL,
    password_hash  TEXT         NOT NULL,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    phone          VARCHAR(20),
    role           VARCHAR(10)  NOT NULL,
    is_active      BOOLEAN      NOT NULL DEFAULT true,
    created_at     TIMESTAMP    NOT NULL DEFAULT now(),
    updated_at     TIMESTAMP    NOT NULL DEFAULT now(),
    CONSTRAINT pk_users          PRIMARY KEY (user_id),
    CONSTRAINT uq_users_username UNIQUE (username),
    CONSTRAINT uq_users_email    UNIQUE (email),
    CONSTRAINT chk_users_role    CHECK (role IN ('student', 'lecturer', 'admin')),
    -- simple email shape: something@something.something, no spaces
    CONSTRAINT chk_users_email   CHECK (email ~ '^[^@ ]+@[^@ ]+\.[^@ ]+$'),
    -- Sierra Leone number: +232 followed by 8 digits (phone is optional)
    CONSTRAINT chk_users_phone   CHECK (phone IS NULL OR phone ~ '^\+232[0-9]{8}$')
);


-- ---------------------------------------------------------------------
-- 3. students : extra details for users with the student role (1:1 with users)
--    Deleting a user also deletes the matching student row (CASCADE).
-- ---------------------------------------------------------------------
CREATE TABLE students (
    user_id         INTEGER,
    student_number  VARCHAR(15) NOT NULL,
    department_id   INTEGER     NOT NULL,
    year_of_study   SMALLINT    NOT NULL DEFAULT 1,
    CONSTRAINT pk_students          PRIMARY KEY (user_id),
    CONSTRAINT uq_students_number   UNIQUE (student_number),
    CONSTRAINT fk_students_user     FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_students_dept     FOREIGN KEY (department_id)
        REFERENCES departments (department_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_students_year    CHECK (year_of_study BETWEEN 1 AND 4)
);


-- ---------------------------------------------------------------------
-- 4. lecturers : extra details for users with the lecturer role (1:1 with users)
-- ---------------------------------------------------------------------
CREATE TABLE lecturers (
    user_id         INTEGER,
    staff_number    VARCHAR(15)  NOT NULL,
    department_id   INTEGER      NOT NULL,
    specialisation  VARCHAR(100),
    CONSTRAINT pk_lecturers         PRIMARY KEY (user_id),
    CONSTRAINT uq_lecturers_number  UNIQUE (staff_number),
    CONSTRAINT fk_lecturers_user    FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_lecturers_dept    FOREIGN KEY (department_id)
        REFERENCES departments (department_id) ON DELETE RESTRICT ON UPDATE CASCADE
);


-- ---------------------------------------------------------------------
-- 5. admins : extra details for users with the admin role (1:1 with users)
-- ---------------------------------------------------------------------
CREATE TABLE admins (
    user_id    INTEGER,
    job_title  VARCHAR(50) NOT NULL,
    CONSTRAINT pk_admins        PRIMARY KEY (user_id),
    CONSTRAINT fk_admins_user   FOREIGN KEY (user_id)
        REFERENCES users (user_id) ON DELETE CASCADE ON UPDATE CASCADE
);


-- ---------------------------------------------------------------------
-- 6. courses : each course has one department and one lecturer
-- ---------------------------------------------------------------------
CREATE TABLE courses (
    course_id      SERIAL,
    course_code    VARCHAR(10)  NOT NULL,
    title          VARCHAR(100) NOT NULL,
    credit_hours   SMALLINT     NOT NULL,
    department_id  INTEGER      NOT NULL,
    lecturer_id    INTEGER      NOT NULL,
    created_at     TIMESTAMP    NOT NULL DEFAULT now(),
    updated_at     TIMESTAMP    NOT NULL DEFAULT now(),
    CONSTRAINT pk_courses          PRIMARY KEY (course_id),
    CONSTRAINT uq_courses_code     UNIQUE (course_code),
    CONSTRAINT fk_courses_dept     FOREIGN KEY (department_id)
        REFERENCES departments (department_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_courses_lecturer FOREIGN KEY (lecturer_id)
        REFERENCES lecturers (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_courses_credits CHECK (credit_hours BETWEEN 1 AND 6)
);


-- ---------------------------------------------------------------------
-- 7. enrolments : links students to courses (many-to-many)
--    RESTRICT is used so a student or course with enrolments cannot be
--    deleted by mistake. Use is_active or status = 'dropped' instead.
-- ---------------------------------------------------------------------
CREATE TABLE enrolments (
    enrolment_id  SERIAL,
    student_id    INTEGER     NOT NULL,
    course_id     INTEGER     NOT NULL,
    enrolled_on   DATE        NOT NULL DEFAULT current_date,
    status        VARCHAR(10) NOT NULL DEFAULT 'active',
    CONSTRAINT pk_enrolments         PRIMARY KEY (enrolment_id),
    -- business rule: a student cannot enrol twice in the same course
    CONSTRAINT uq_enrolments_pair    UNIQUE (student_id, course_id),
    CONSTRAINT fk_enrolments_student FOREIGN KEY (student_id)
        REFERENCES students (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_enrolments_course  FOREIGN KEY (course_id)
        REFERENCES courses (course_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_enrolments_status CHECK (status IN ('active', 'dropped', 'completed'))
);


-- ---------------------------------------------------------------------
-- 8. materials : lessons and files that belong to a course
--    If a course is removed, its materials are removed too (CASCADE).
-- ---------------------------------------------------------------------
CREATE TABLE materials (
    material_id  SERIAL,
    course_id    INTEGER      NOT NULL,
    title        VARCHAR(100) NOT NULL,
    description  TEXT,
    file_url     TEXT         NOT NULL,
    uploaded_by  INTEGER      NOT NULL,
    uploaded_at  TIMESTAMP    NOT NULL DEFAULT now(),
    CONSTRAINT pk_materials          PRIMARY KEY (material_id),
    CONSTRAINT fk_materials_course   FOREIGN KEY (course_id)
        REFERENCES courses (course_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_materials_lecturer FOREIGN KEY (uploaded_by)
        REFERENCES lecturers (user_id) ON DELETE RESTRICT ON UPDATE CASCADE
);


-- ---------------------------------------------------------------------
-- 9. assignments : work set by a lecturer for a course
-- ---------------------------------------------------------------------
CREATE TABLE assignments (
    assignment_id  SERIAL,
    course_id      INTEGER       NOT NULL,
    title          VARCHAR(100)  NOT NULL,
    description    TEXT,
    due_date       TIMESTAMP     NOT NULL,
    max_score      NUMERIC(5,2)  NOT NULL,
    created_at     TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT pk_assignments         PRIMARY KEY (assignment_id),
    -- a course cannot have two assignments with the same title
    CONSTRAINT uq_assignments_title   UNIQUE (course_id, title),
    CONSTRAINT fk_assignments_course  FOREIGN KEY (course_id)
        REFERENCES courses (course_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_assignments_max    CHECK (max_score > 0)
);


-- ---------------------------------------------------------------------
-- 10. submissions : a student's answer to an assignment
--     is_late is filled in by the sample data now and by a trigger later
-- ---------------------------------------------------------------------
CREATE TABLE submissions (
    submission_id  SERIAL,
    assignment_id  INTEGER   NOT NULL,
    student_id     INTEGER   NOT NULL,
    answer_text    TEXT,
    file_url       TEXT,
    submitted_at   TIMESTAMP NOT NULL DEFAULT now(),
    is_late        BOOLEAN   NOT NULL DEFAULT false,
    CONSTRAINT pk_submissions            PRIMARY KEY (submission_id),
    -- business rule: one submission per student per assignment
    CONSTRAINT uq_submissions_pair       UNIQUE (assignment_id, student_id),
    CONSTRAINT fk_submissions_assignment FOREIGN KEY (assignment_id)
        REFERENCES assignments (assignment_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_submissions_student    FOREIGN KEY (student_id)
        REFERENCES students (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    -- a submission must contain an answer or a file
    CONSTRAINT chk_submissions_content   CHECK (answer_text IS NOT NULL OR file_url IS NOT NULL)
);


-- ---------------------------------------------------------------------
-- 11. grades : the score and feedback for one submission (1:1)
--     The upper limit (score <= assignment max_score) cannot be a CHECK
--     because it needs another table. A trigger will enforce it in Phase 4.
-- ---------------------------------------------------------------------
CREATE TABLE grades (
    grade_id       SERIAL,
    submission_id  INTEGER      NOT NULL,
    score          NUMERIC(5,2) NOT NULL,
    feedback       TEXT,
    graded_by      INTEGER      NOT NULL,
    graded_at      TIMESTAMP    NOT NULL DEFAULT now(),
    CONSTRAINT pk_grades            PRIMARY KEY (grade_id),
    CONSTRAINT uq_grades_submission UNIQUE (submission_id),
    CONSTRAINT fk_grades_submission FOREIGN KEY (submission_id)
        REFERENCES submissions (submission_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_grades_lecturer   FOREIGN KEY (graded_by)
        REFERENCES lecturers (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_grades_score     CHECK (score >= 0)
);


-- ---------------------------------------------------------------------
-- 12. audit_logs : history of changes (filled by triggers in Phase 4)
--     No foreign keys on purpose, so log rows stay even if records are removed.
-- ---------------------------------------------------------------------
CREATE TABLE audit_logs (
    log_id      SERIAL,
    table_name  VARCHAR(50) NOT NULL,
    record_id   INTEGER,
    action      VARCHAR(10) NOT NULL,
    old_value   TEXT,
    new_value   TEXT,
    changed_at  TIMESTAMP   NOT NULL DEFAULT now(),
    CONSTRAINT pk_audit_logs     PRIMARY KEY (log_id),
    CONSTRAINT chk_audit_action  CHECK (action IN ('INSERT', 'UPDATE', 'DELETE'))
);


-- ---------------------------------------------------------------------
-- Check: list the tables that were created (should show 12 rows)
-- ---------------------------------------------------------------------
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
ORDER BY table_name;
