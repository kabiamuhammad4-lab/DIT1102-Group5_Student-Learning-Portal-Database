"""Data access classes (DAOs) for the Student Learning Portal.

There is one class for each main table or report. The PyQt6 screens call these
methods and never write SQL themselves.

How the methods work
    * Methods that read data return dictionaries (one per row) or a list of them.
      The OOP 1 classes can be built from these, for example Student(**row).
    * Methods that change data run inside a transaction (see db.py).
    * Enrolling, submitting and grading go through the stored procedures
      (sp_enrol_student, sp_submit_assignment, sp_record_grade), so the database
      rules are always checked.
    * Every value is sent as a parameter (%s). No SQL is built from user input.
    * If the database refuses something, a DatabaseError is raised with a message
      that can be shown to the user.
"""

from typing import Any, Optional

from db import (
    DatabaseError,
    call_procedure,
    execute,
    execute_returning,
    fetch_all,
    fetch_one,
    get_cursor,
)

Row = dict[str, Any]

# Columns of the users table that are safe to return (never the password hash)
_USER_COLUMNS = ("user_id, username, email, first_name, last_name, phone, "
                 "role, is_active, created_at, updated_at")


# =====================================================================
# Users (login and common user details)
# =====================================================================
class UserDAO:
    """Works with the users table. Student, lecturer and admin details are in their own DAOs."""

    @staticmethod
    def authenticate(username: str, password: str) -> Optional[Row]:
        """Check a login. Returns the user (without the hash) or None if it is wrong.

        The password is compared inside PostgreSQL with crypt(), so the hash never
        leaves the database.
        """
        return fetch_one(
            """SELECT user_id, username, email, first_name, last_name, phone, role
               FROM users
               WHERE username = %s
                 AND is_active = true
                 AND password_hash = crypt(%s, password_hash)""",
            (username, password),
        )

    @staticmethod
    def get_by_id(user_id: int) -> Optional[Row]:
        return fetch_one(f"SELECT {_USER_COLUMNS} FROM users WHERE user_id = %s", (user_id,))

    @staticmethod
    def get_by_username(username: str) -> Optional[Row]:
        return fetch_one(f"SELECT {_USER_COLUMNS} FROM users WHERE username = %s", (username,))

    @staticmethod
    def get_all(role: Optional[str] = None) -> list[Row]:
        """All users, or only the users with one role ('student', 'lecturer', 'admin')."""
        if role:
            return fetch_all(
                f"SELECT {_USER_COLUMNS} FROM users WHERE role = %s ORDER BY last_name, first_name",
                (role,),
            )
        return fetch_all(f"SELECT {_USER_COLUMNS} FROM users ORDER BY last_name, first_name")

    @staticmethod
    def update(user_id: int, email: str, first_name: str, last_name: str,
               phone: Optional[str]) -> int:
        """Change the basic details of a user. Returns the number of rows changed."""
        return execute(
            """UPDATE users
               SET email = %s, first_name = %s, last_name = %s, phone = %s
               WHERE user_id = %s""",
            (email, first_name, last_name, phone, user_id),
        )

    @staticmethod
    def change_password(user_id: int, new_password: str) -> int:
        """Save a new password. It is hashed by PostgreSQL before it is stored."""
        return execute(
            "UPDATE users SET password_hash = crypt(%s, gen_salt('bf')) WHERE user_id = %s",
            (new_password, user_id),
        )

    @staticmethod
    def set_active(user_id: int, is_active: bool) -> int:
        """Switch an account on or off. Use this instead of deleting users with history."""
        return execute("UPDATE users SET is_active = %s WHERE user_id = %s", (is_active, user_id))

    @staticmethod
    def delete(user_id: int) -> int:
        """Delete a user and the matching student, lecturer or admin row.

        The database refuses this if the user has enrolments, submissions or grades.
        """
        return execute("DELETE FROM users WHERE user_id = %s", (user_id,))


def _insert_user(cursor, username, email, password, first_name, last_name, phone, role) -> int:
    """Insert one row in users with a hashed password. Returns the new user_id.

    It uses the cursor of the caller, so the insert can be part of a bigger transaction.
    """
    cursor.execute(
        """INSERT INTO users (username, email, password_hash, first_name, last_name, phone, role)
           VALUES (%s, %s, crypt(%s, gen_salt('bf')), %s, %s, %s, %s)
           RETURNING user_id""",
        (username, email, password, first_name, last_name, phone, role),
    )
    return cursor.fetchone()["user_id"]


# =====================================================================
# Students
# =====================================================================
class StudentDAO:
    _SELECT = """SELECT st.user_id, st.student_number, u.username, u.email,
                        u.first_name, u.last_name, u.phone, u.is_active,
                        st.department_id, d.department_name, st.year_of_study
                 FROM students st
                 JOIN users u        ON u.user_id = st.user_id
                 JOIN departments d  ON d.department_id = st.department_id"""
    _ORDER = " ORDER BY u.last_name, u.first_name"

    @staticmethod
    def get_all() -> list[Row]:
        return fetch_all(StudentDAO._SELECT + StudentDAO._ORDER)

    @staticmethod
    def get_by_id(user_id: int) -> Optional[Row]:
        return fetch_one(StudentDAO._SELECT + " WHERE st.user_id = %s", (user_id,))

    @staticmethod
    def get_by_department(department_id: int) -> list[Row]:
        return fetch_all(StudentDAO._SELECT + " WHERE st.department_id = %s" + StudentDAO._ORDER,
                         (department_id,))

    @staticmethod
    def search(text: str) -> list[Row]:
        """Find students by first name, last name or student number."""
        pattern = f"%{text}%"
        return fetch_all(
            StudentDAO._SELECT
            + """ WHERE u.first_name ILIKE %s OR u.last_name ILIKE %s
                     OR st.student_number ILIKE %s"""
            + StudentDAO._ORDER,
            (pattern, pattern, pattern),
        )

    @staticmethod
    def create(username: str, email: str, password: str, first_name: str, last_name: str,
               phone: Optional[str], student_number: str, department_id: int,
               year_of_study: int = 1) -> int:
        """Create the user and the student row together. Returns the new user_id.

        Both inserts are in one transaction, so a half-created student is never saved.
        """
        with get_cursor() as cursor:
            user_id = _insert_user(cursor, username, email, password,
                                   first_name, last_name, phone, "student")
            cursor.execute(
                """INSERT INTO students (user_id, student_number, department_id, year_of_study)
                   VALUES (%s, %s, %s, %s)""",
                (user_id, student_number, department_id, year_of_study),
            )
            return user_id

    @staticmethod
    def update(user_id: int, email: str, first_name: str, last_name: str,
               phone: Optional[str], department_id: int, year_of_study: int) -> bool:
        """Update the user details and the student details together."""
        with get_cursor() as cursor:
            cursor.execute(
                """UPDATE users SET email = %s, first_name = %s, last_name = %s, phone = %s
                   WHERE user_id = %s""",
                (email, first_name, last_name, phone, user_id),
            )
            cursor.execute(
                """UPDATE students SET department_id = %s, year_of_study = %s
                   WHERE user_id = %s""",
                (department_id, year_of_study, user_id),
            )
            return cursor.rowcount == 1

    @staticmethod
    def delete(user_id: int) -> int:
        """Delete a student. Refused by the database if the student has enrolments."""
        return execute("DELETE FROM users WHERE user_id = %s AND role = 'student'", (user_id,))


# =====================================================================
# Lecturers
# =====================================================================
class LecturerDAO:
    _SELECT = """SELECT l.user_id, l.staff_number, u.username, u.email,
                        u.first_name, u.last_name, u.phone, u.is_active,
                        l.department_id, d.department_name, l.specialisation
                 FROM lecturers l
                 JOIN users u        ON u.user_id = l.user_id
                 JOIN departments d  ON d.department_id = l.department_id"""
    _ORDER = " ORDER BY u.last_name, u.first_name"

    @staticmethod
    def get_all() -> list[Row]:
        return fetch_all(LecturerDAO._SELECT + LecturerDAO._ORDER)

    @staticmethod
    def get_by_id(user_id: int) -> Optional[Row]:
        return fetch_one(LecturerDAO._SELECT + " WHERE l.user_id = %s", (user_id,))

    @staticmethod
    def create(username: str, email: str, password: str, first_name: str, last_name: str,
               phone: Optional[str], staff_number: str, department_id: int,
               specialisation: Optional[str] = None) -> int:
        with get_cursor() as cursor:
            user_id = _insert_user(cursor, username, email, password,
                                   first_name, last_name, phone, "lecturer")
            cursor.execute(
                """INSERT INTO lecturers (user_id, staff_number, department_id, specialisation)
                   VALUES (%s, %s, %s, %s)""",
                (user_id, staff_number, department_id, specialisation),
            )
            return user_id

    @staticmethod
    def update(user_id: int, email: str, first_name: str, last_name: str,
               phone: Optional[str], department_id: int,
               specialisation: Optional[str]) -> bool:
        with get_cursor() as cursor:
            cursor.execute(
                """UPDATE users SET email = %s, first_name = %s, last_name = %s, phone = %s
                   WHERE user_id = %s""",
                (email, first_name, last_name, phone, user_id),
            )
            cursor.execute(
                """UPDATE lecturers SET department_id = %s, specialisation = %s
                   WHERE user_id = %s""",
                (department_id, specialisation, user_id),
            )
            return cursor.rowcount == 1

    @staticmethod
    def delete(user_id: int) -> int:
        """Delete a lecturer. Refused by the database if the lecturer still has courses."""
        return execute("DELETE FROM users WHERE user_id = %s AND role = 'lecturer'", (user_id,))


# =====================================================================
# Admins
# =====================================================================
class AdminDAO:
    _SELECT = """SELECT a.user_id, u.username, u.email, u.first_name, u.last_name,
                        u.phone, u.is_active, a.job_title
                 FROM admins a
                 JOIN users u ON u.user_id = a.user_id"""

    @staticmethod
    def get_all() -> list[Row]:
        return fetch_all(AdminDAO._SELECT + " ORDER BY u.last_name, u.first_name")

    @staticmethod
    def get_by_id(user_id: int) -> Optional[Row]:
        return fetch_one(AdminDAO._SELECT + " WHERE a.user_id = %s", (user_id,))

    @staticmethod
    def create(username: str, email: str, password: str, first_name: str, last_name: str,
               phone: Optional[str], job_title: str) -> int:
        with get_cursor() as cursor:
            user_id = _insert_user(cursor, username, email, password,
                                   first_name, last_name, phone, "admin")
            cursor.execute("INSERT INTO admins (user_id, job_title) VALUES (%s, %s)",
                           (user_id, job_title))
            return user_id

    @staticmethod
    def update(user_id: int, email: str, first_name: str, last_name: str,
               phone: Optional[str], job_title: str) -> bool:
        with get_cursor() as cursor:
            cursor.execute(
                """UPDATE users SET email = %s, first_name = %s, last_name = %s, phone = %s
                   WHERE user_id = %s""",
                (email, first_name, last_name, phone, user_id),
            )
            cursor.execute("UPDATE admins SET job_title = %s WHERE user_id = %s",
                           (job_title, user_id))
            return cursor.rowcount == 1

    @staticmethod
    def delete(user_id: int) -> int:
        return execute("DELETE FROM users WHERE user_id = %s AND role = 'admin'", (user_id,))


# =====================================================================
# Departments
# =====================================================================
class DepartmentDAO:
    @staticmethod
    def get_all() -> list[Row]:
        return fetch_all("SELECT department_id, department_name FROM departments "
                         "ORDER BY department_name")

    @staticmethod
    def get_by_id(department_id: int) -> Optional[Row]:
        return fetch_one("SELECT department_id, department_name FROM departments "
                         "WHERE department_id = %s", (department_id,))

    @staticmethod
    def create(department_name: str) -> int:
        row = execute_returning(
            "INSERT INTO departments (department_name) VALUES (%s) RETURNING department_id",
            (department_name,),
        )
        return row["department_id"]

    @staticmethod
    def update(department_id: int, department_name: str) -> int:
        return execute("UPDATE departments SET department_name = %s WHERE department_id = %s",
                       (department_name, department_id))

    @staticmethod
    def delete(department_id: int) -> int:
        """Refused by the database if students, lecturers or courses belong to it."""
        return execute("DELETE FROM departments WHERE department_id = %s", (department_id,))


# =====================================================================
# Courses
# =====================================================================
class CourseDAO:
    _SELECT = """SELECT c.course_id, c.course_code, c.title, c.credit_hours,
                        c.department_id, d.department_name,
                        c.lecturer_id, u.first_name || ' ' || u.last_name AS lecturer_name
                 FROM courses c
                 JOIN departments d ON d.department_id = c.department_id
                 JOIN users u       ON u.user_id = c.lecturer_id"""
    _ORDER = " ORDER BY c.course_code"

    @staticmethod
    def get_all() -> list[Row]:
        return fetch_all(CourseDAO._SELECT + CourseDAO._ORDER)

    @staticmethod
    def get_by_id(course_id: int) -> Optional[Row]:
        return fetch_one(CourseDAO._SELECT + " WHERE c.course_id = %s", (course_id,))

    @staticmethod
    def get_by_code(course_code: str) -> Optional[Row]:
        return fetch_one(CourseDAO._SELECT + " WHERE c.course_code = %s", (course_code,))

    @staticmethod
    def get_by_lecturer(lecturer_id: int) -> list[Row]:
        return fetch_all(CourseDAO._SELECT + " WHERE c.lecturer_id = %s" + CourseDAO._ORDER,
                         (lecturer_id,))

    @staticmethod
    def get_for_student(student_id: int) -> list[Row]:
        """The courses a student is actively enrolled in."""
        return fetch_all(
            CourseDAO._SELECT
            + """ JOIN enrolments e ON e.course_id = c.course_id
                  WHERE e.student_id = %s AND e.status = 'active'"""
            + CourseDAO._ORDER,
            (student_id,),
        )

    @staticmethod
    def create(course_code: str, title: str, credit_hours: int,
               department_id: int, lecturer_id: int) -> int:
        row = execute_returning(
            """INSERT INTO courses (course_code, title, credit_hours, department_id, lecturer_id)
               VALUES (%s, %s, %s, %s, %s) RETURNING course_id""",
            (course_code, title, credit_hours, department_id, lecturer_id),
        )
        return row["course_id"]

    @staticmethod
    def update(course_id: int, title: str, credit_hours: int,
               department_id: int, lecturer_id: int) -> int:
        return execute(
            """UPDATE courses
               SET title = %s, credit_hours = %s, department_id = %s, lecturer_id = %s
               WHERE course_id = %s""",
            (title, credit_hours, department_id, lecturer_id, course_id),
        )

    @staticmethod
    def delete(course_id: int) -> int:
        """Refused by the database if the course has enrolments or submissions."""
        return execute("DELETE FROM courses WHERE course_id = %s", (course_id,))


# =====================================================================
# Enrolments
# =====================================================================
class EnrolmentDAO:
    @staticmethod
    def enrol(student_id: int, course_id: int) -> None:
        """Enrol a student. Uses sp_enrol_student, which refuses duplicates."""
        call_procedure("sp_enrol_student", student_id, course_id)

    @staticmethod
    def drop(student_id: int, course_id: int) -> int:
        """Mark an enrolment as dropped (the history stays in the database)."""
        return execute(
            """UPDATE enrolments SET status = 'dropped'
               WHERE student_id = %s AND course_id = %s""",
            (student_id, course_id),
        )

    @staticmethod
    def get_by_student(student_id: int) -> list[Row]:
        return fetch_all(
            """SELECT e.enrolment_id, c.course_id, c.course_code, c.title,
                      c.credit_hours, e.status, e.enrolled_on
               FROM enrolments e
               JOIN courses c ON c.course_id = e.course_id
               WHERE e.student_id = %s
               ORDER BY c.course_code""",
            (student_id,),
        )

    @staticmethod
    def get_by_course(course_id: int) -> list[Row]:
        """The class list of a course (uses the v_course_roster view)."""
        return fetch_all(
            """SELECT student_number, student_name, student_department,
                      enrolment_status, enrolled_on
               FROM v_course_roster
               WHERE course_id = %s
               ORDER BY student_name""",
            (course_id,),
        )

    @staticmethod
    def delete(student_id: int, course_id: int) -> int:
        """Remove an enrolment completely (for admins; normally use drop)."""
        return execute("DELETE FROM enrolments WHERE student_id = %s AND course_id = %s",
                       (student_id, course_id))


# =====================================================================
# Materials
# =====================================================================
class MaterialDAO:
    @staticmethod
    def get_by_course(course_id: int) -> list[Row]:
        return fetch_all(
            """SELECT material_id, course_id, title, description, file_url,
                      uploaded_by, uploaded_at
               FROM materials
               WHERE course_id = %s
               ORDER BY uploaded_at""",
            (course_id,),
        )

    @staticmethod
    def get_by_id(material_id: int) -> Optional[Row]:
        return fetch_one(
            """SELECT material_id, course_id, title, description, file_url,
                      uploaded_by, uploaded_at
               FROM materials WHERE material_id = %s""",
            (material_id,),
        )

    @staticmethod
    def create(course_id: int, title: str, description: Optional[str],
               file_url: str, uploaded_by: int) -> int:
        row = execute_returning(
            """INSERT INTO materials (course_id, title, description, file_url, uploaded_by)
               VALUES (%s, %s, %s, %s, %s) RETURNING material_id""",
            (course_id, title, description, file_url, uploaded_by),
        )
        return row["material_id"]

    @staticmethod
    def update(material_id: int, title: str, description: Optional[str], file_url: str) -> int:
        return execute(
            """UPDATE materials SET title = %s, description = %s, file_url = %s
               WHERE material_id = %s""",
            (title, description, file_url, material_id),
        )

    @staticmethod
    def delete(material_id: int) -> int:
        return execute("DELETE FROM materials WHERE material_id = %s", (material_id,))


# =====================================================================
# Assignments
# =====================================================================
class AssignmentDAO:
    _SELECT = """SELECT a.assignment_id, a.course_id, c.course_code, a.title,
                        a.description, a.due_date, a.max_score
                 FROM assignments a
                 JOIN courses c ON c.course_id = a.course_id"""

    @staticmethod
    def get_by_course(course_id: int) -> list[Row]:
        return fetch_all(AssignmentDAO._SELECT + " WHERE a.course_id = %s ORDER BY a.due_date",
                         (course_id,))

    @staticmethod
    def get_by_id(assignment_id: int) -> Optional[Row]:
        return fetch_one(AssignmentDAO._SELECT + " WHERE a.assignment_id = %s", (assignment_id,))

    @staticmethod
    def get_by_title(title: str) -> Optional[Row]:
        return fetch_one(AssignmentDAO._SELECT + " WHERE a.title = %s", (title,))

    @staticmethod
    def get_for_student(student_id: int) -> list[Row]:
        """All assignments of the courses a student is enrolled in, with the
        submission and the score if there is one. Good for the student dashboard."""
        return fetch_all(
            """SELECT a.assignment_id, c.course_code, a.title, a.due_date, a.max_score,
                      s.submission_id, s.submitted_at, s.is_late, g.score
               FROM enrolments e
               JOIN assignments a       ON a.course_id = e.course_id
               JOIN courses c           ON c.course_id = a.course_id
               LEFT JOIN submissions s  ON s.assignment_id = a.assignment_id
                                       AND s.student_id = e.student_id
               LEFT JOIN grades g       ON g.submission_id = s.submission_id
               WHERE e.student_id = %s AND e.status = 'active'
               ORDER BY a.due_date""",
            (student_id,),
        )

    @staticmethod
    def create(course_id: int, title: str, description: Optional[str],
               due_date, max_score) -> int:
        row = execute_returning(
            """INSERT INTO assignments (course_id, title, description, due_date, max_score)
               VALUES (%s, %s, %s, %s, %s) RETURNING assignment_id""",
            (course_id, title, description, due_date, max_score),
        )
        return row["assignment_id"]

    @staticmethod
    def update(assignment_id: int, title: str, description: Optional[str],
               due_date, max_score) -> int:
        return execute(
            """UPDATE assignments
               SET title = %s, description = %s, due_date = %s, max_score = %s
               WHERE assignment_id = %s""",
            (title, description, due_date, max_score, assignment_id),
        )

    @staticmethod
    def delete(assignment_id: int) -> int:
        """Refused by the database if students have already submitted work."""
        return execute("DELETE FROM assignments WHERE assignment_id = %s", (assignment_id,))


# =====================================================================
# Submissions
# =====================================================================
class SubmissionDAO:
    @staticmethod
    def submit(assignment_id: int, student_id: int, answer_text: Optional[str],
               file_url: Optional[str] = None) -> int:
        """Submit work. Uses sp_submit_assignment, which checks the enrolment and
        refuses a second submission. Returns the new submission_id."""
        call_procedure("sp_submit_assignment", assignment_id, student_id, answer_text, file_url)
        row = fetch_one(
            "SELECT submission_id FROM submissions WHERE assignment_id = %s AND student_id = %s",
            (assignment_id, student_id),
        )
        return row["submission_id"]

    @staticmethod
    def get_by_id(submission_id: int) -> Optional[Row]:
        return fetch_one(
            """SELECT submission_id, assignment_id, student_id, answer_text, file_url,
                      submitted_at, is_late
               FROM submissions WHERE submission_id = %s""",
            (submission_id,),
        )

    @staticmethod
    def get_by_student(student_id: int) -> list[Row]:
        """A student's own submissions with the grade, if graded."""
        return fetch_all(
            """SELECT s.submission_id, c.course_code, a.title AS assignment_title,
                      s.submitted_at, s.is_late, g.score, a.max_score, g.feedback
               FROM submissions s
               JOIN assignments a  ON a.assignment_id = s.assignment_id
               JOIN courses c      ON c.course_id = a.course_id
               LEFT JOIN grades g  ON g.submission_id = s.submission_id
               WHERE s.student_id = %s
               ORDER BY s.submitted_at DESC""",
            (student_id,),
        )

    @staticmethod
    def get_by_assignment(assignment_id: int) -> list[Row]:
        """All submissions of one assignment (for the lecturer's marking screen)."""
        return fetch_all(
            """SELECT s.submission_id, st.student_number,
                      u.first_name || ' ' || u.last_name AS student_name,
                      s.answer_text, s.file_url, s.submitted_at, s.is_late,
                      g.score, g.feedback
               FROM submissions s
               JOIN students st    ON st.user_id = s.student_id
               JOIN users u        ON u.user_id = st.user_id
               LEFT JOIN grades g  ON g.submission_id = s.submission_id
               WHERE s.assignment_id = %s
               ORDER BY u.last_name, u.first_name""",
            (assignment_id,),
        )

    @staticmethod
    def update_answer(submission_id: int, answer_text: str) -> int:
        """Let a student change an answer, but only while it has no grade.
        Returns 0 if the submission is already graded."""
        return execute(
            """UPDATE submissions SET answer_text = %s
               WHERE submission_id = %s
                 AND NOT EXISTS (SELECT 1 FROM grades WHERE submission_id = %s)""",
            (answer_text, submission_id, submission_id),
        )

    @staticmethod
    def delete(submission_id: int) -> int:
        """Refused by the database if the submission has a grade."""
        return execute("DELETE FROM submissions WHERE submission_id = %s", (submission_id,))


# =====================================================================
# Grades
# =====================================================================
class GradeDAO:
    @staticmethod
    def record(submission_id: int, lecturer_id: int, score, feedback: Optional[str] = None) -> None:
        """Give a grade, or change an existing one. Uses sp_record_grade, which checks
        that the lecturer teaches the course and that the score is not above the maximum."""
        call_procedure("sp_record_grade", submission_id, lecturer_id, score, feedback)

    @staticmethod
    def get_by_submission(submission_id: int) -> Optional[Row]:
        return fetch_one(
            """SELECT grade_id, submission_id, score, feedback, graded_by, graded_at
               FROM grades WHERE submission_id = %s""",
            (submission_id,),
        )

    @staticmethod
    def delete(grade_id: int) -> int:
        return execute("DELETE FROM grades WHERE grade_id = %s", (grade_id,))


# =====================================================================
# Reports (views, functions and the audit log)
# =====================================================================
class ReportDAO:
    @staticmethod
    def transcript(student_id: int) -> list[Row]:
        """Every graded item of a student, with percentage and letter grade."""
        return fetch_all(
            """SELECT course_code, course_title, assignment_title, score, max_score,
                      percentage, letter_grade, graded_at
               FROM v_student_transcript
               WHERE student_id = %s
               ORDER BY course_code, assignment_title""",
            (student_id,),
        )

    @staticmethod
    def lecturer_workload() -> list[Row]:
        return fetch_all(
            """SELECT lecturer_id, lecturer_name, courses, active_enrolments,
                      assignments, submissions_to_grade
               FROM v_lecturer_workload
               ORDER BY lecturer_name"""
        )

    @staticmethod
    def pending_submissions(lecturer_id: Optional[int] = None) -> list[Row]:
        """Submissions that still need a grade (all, or only for one lecturer)."""
        columns = """submission_id, course_code, assignment_title, student_name,
                     submitted_at, is_late, due_date"""
        if lecturer_id is not None:
            return fetch_all(
                f"SELECT {columns} FROM v_pending_submissions WHERE grader_id = %s "
                "ORDER BY due_date, student_name",
                (lecturer_id,),
            )
        return fetch_all(f"SELECT {columns} FROM v_pending_submissions "
                         "ORDER BY due_date, student_name")

    @staticmethod
    def course_performance() -> list[Row]:
        return fetch_all(
            """SELECT course_code, course_title, graded_items, average_percentage,
                      best_percentage, lowest_percentage
               FROM v_course_performance
               ORDER BY course_code"""
        )

    @staticmethod
    def student_average(student_id: int):
        """Average percentage of a student, or None if nothing is graded yet."""
        return fetch_one("SELECT fn_student_average(%s) AS value", (student_id,))["value"]

    @staticmethod
    def student_gpa(student_id: int):
        """GPA on a 4.0 scale, or None if nothing is graded yet."""
        return fetch_one("SELECT fn_student_gpa(%s) AS value", (student_id,))["value"]

    @staticmethod
    def letter_grade(percentage) -> Optional[str]:
        return fetch_one("SELECT fn_letter_grade(%s) AS value", (percentage,))["value"]

    @staticmethod
    def audit_log(limit: int = 50) -> list[Row]:
        """The most recent changes recorded by the audit trigger."""
        return fetch_all(
            """SELECT log_id, table_name, record_id, action, old_value, new_value, changed_at
               FROM audit_logs
               ORDER BY log_id DESC
               LIMIT %s""",
            (limit,),
        )
