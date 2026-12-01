"""Test script for the database connection and the data access classes.

How to run (from the python folder, with the .env file filled in):
    python test_db.py

What it does
    * checks that Python can connect to learning_portal_db
    * checks login, create / read / update / delete, enrolment, submission and grading
    * checks that the database refuses wrong actions with a clear message
    * removes everything it created, so the sample data stays as it was

It expects the sample data from 02_sample_data.sql and the files 04 to 07 to be
installed. Run it BEFORE you add your own data, because some checks count rows.
"""

import sys
from decimal import Decimal

from dao import (
    AssignmentDAO,
    CourseDAO,
    DepartmentDAO,
    EnrolmentDAO,
    GradeDAO,
    ReportDAO,
    StudentDAO,
    SubmissionDAO,
    UserDAO,
)
from db import DatabaseError, check_connection, execute, fetch_one

results = []


def check(name, condition):
    """Print PASS or FAIL for one check and remember the result."""
    results.append(bool(condition))
    print(f"[{'PASS' if condition else 'FAIL'}] {name}")


def expect_error(name, function, *args, contains):
    """The call must raise a DatabaseError whose message contains the given text."""
    try:
        function(*args)
    except DatabaseError as error:
        check(f"{name}  -> \"{error}\"", contains.lower() in str(error).lower())
    else:
        check(f"{name} (no error was raised)", False)


def user_id(username):
    return UserDAO.get_by_username(username)["user_id"]


# ---------------------------------------------------------------------
# 1. Connection and sample data
# ---------------------------------------------------------------------
def test_connection():
    print("\n--- Connection ---")
    info = check_connection()
    check("Connected to learning_portal_db", info["database_name"] == "learning_portal_db")
    print("    " + info["server_version"].split(",")[0])
    check("Sample users are present (18)", len(UserDAO.get_all()) == 18)
    check("Departments are present (3)", len(DepartmentDAO.get_all()) == 3)


# ---------------------------------------------------------------------
# 2. Login
# ---------------------------------------------------------------------
def test_login():
    print("\n--- Login ---")
    user = UserDAO.authenticate("fatmata.sesay", "Student@123")
    check("Correct password is accepted", user is not None and user["role"] == "student")
    check("The password hash is not returned", user is not None and "password_hash" not in user)
    check("Wrong password is refused", UserDAO.authenticate("fatmata.sesay", "wrong") is None)
    check("Unknown user is refused", UserDAO.authenticate("nobody", "Student@123") is None)
    check("SQL injection text does not log in",
          UserDAO.authenticate("x' OR '1'='1", "x' OR '1'='1") is None)


# ---------------------------------------------------------------------
# 3. CRUD on departments
# ---------------------------------------------------------------------
def test_departments():
    print("\n--- Departments (create, read, update, delete) ---")
    department_id = DepartmentDAO.create("Test Department")
    try:
        check("Create: new department found",
              DepartmentDAO.get_by_id(department_id)["department_name"] == "Test Department")
        check("Update: one row changed",
              DepartmentDAO.update(department_id, "Test Department Renamed") == 1)
        check("Read: new name is saved",
              DepartmentDAO.get_by_id(department_id)["department_name"] == "Test Department Renamed")
        expect_error("Duplicate department name is refused", DepartmentDAO.create,
                     "Test Department Renamed", contains="already exists")
    finally:
        check("Delete: one row removed", DepartmentDAO.delete(department_id) == 1)
    check("Delete: department is gone", DepartmentDAO.get_by_id(department_id) is None)


# ---------------------------------------------------------------------
# 4. CRUD on students (user + student rows in one transaction)
# ---------------------------------------------------------------------
def test_students():
    print("\n--- Students (create, read, update, delete) ---")
    execute("DELETE FROM users WHERE username = %s", ("test.student",))  # clean an old run
    software = next(d for d in DepartmentDAO.get_all() if d["department_name"] == "Software Engineering")
    new_id = StudentDAO.create("test.student", "test.student@portal.edu.sl", "Test@12345",
                               "Test", "Student", "+23276000111", "STU-TEST-001",
                               software["department_id"], 1)
    try:
        student = StudentDAO.get_by_id(new_id)
        check("Create: student found with department name",
              student is not None and student["department_name"] == "Software Engineering")
        check("The new student can log in", UserDAO.authenticate("test.student", "Test@12345") is not None)
        check("Search by name finds the student",
              any(s["user_id"] == new_id for s in StudentDAO.search("Tes")))
        check("Update: row changed",
              StudentDAO.update(new_id, "test.student@portal.edu.sl", "Test", "Student",
                                "+23276000222", software["department_id"], 2))
        check("Read: year of study is saved", StudentDAO.get_by_id(new_id)["year_of_study"] == 2)
        # The user row is inserted first and the student row fails (same student number),
        # so the whole transaction must be rolled back and no half-made user may remain.
        expect_error("Duplicate student number is refused", StudentDAO.create,
                     "test.student2", "test.student2@portal.edu.sl", "Test@12345", "A", "B", None,
                     "STU-TEST-001", software["department_id"], 1, contains="already exists")
        check("A refused create leaves no half-made user",
              UserDAO.get_by_username("test.student2") is None)
    finally:
        check("Delete: one row removed", StudentDAO.delete(new_id) == 1)
    check("Delete: student is gone", StudentDAO.get_by_id(new_id) is None)


# ---------------------------------------------------------------------
# 5. Enrolments
# ---------------------------------------------------------------------
def test_enrolments():
    print("\n--- Enrolments (stored procedure sp_enrol_student) ---")
    student = user_id("lamin.samura")
    course = CourseDAO.get_by_code("BIS201")["course_id"]
    EnrolmentDAO.delete(student, course)  # clean an old run
    try:
        EnrolmentDAO.enrol(student, course)
        codes = [e["course_code"] for e in EnrolmentDAO.get_by_student(student)]
        check("Enrol: BIS201 is in the student's list", "BIS201" in codes)
        expect_error("Enrolling twice is refused", EnrolmentDAO.enrol, student, course,
                     contains="already enrolled")
        expect_error("Enrolling in a missing course is refused", EnrolmentDAO.enrol, student, 99999,
                     contains="does not exist")
        check("Drop: one row changed", EnrolmentDAO.drop(student, course) == 1)
        status = [e["status"] for e in EnrolmentDAO.get_by_student(student)
                  if e["course_code"] == "BIS201"][0]
        check("Drop: status is dropped", status == "dropped")
        EnrolmentDAO.enrol(student, course)
        status = [e["status"] for e in EnrolmentDAO.get_by_student(student)
                  if e["course_code"] == "BIS201"][0]
        check("Enrol again: a dropped enrolment becomes active", status == "active")
        roster = EnrolmentDAO.get_by_course(course)
        check("Class list of BIS201 includes the student",
              any(r["student_name"] == "Lamin Samura" for r in roster))
    finally:
        EnrolmentDAO.delete(student, course)
    check("Clean-up: Lamin is back to one course", len(EnrolmentDAO.get_by_student(student)) == 1)


# ---------------------------------------------------------------------
# 6. Submissions and grades
# ---------------------------------------------------------------------
def test_submit_and_grade():
    print("\n--- Submissions and grades (procedures and triggers) ---")
    student = user_id("isatu.mansaray")
    lecturer = user_id("isata.kallon")        # teaches DCOMP114
    other_lecturer = user_id("joseph.davies")  # does not teach DCOMP114
    assignment = AssignmentDAO.get_by_title("Assignment 3: Triggers and Procedures")
    max_log = fetch_one("SELECT COALESCE(MAX(log_id), 0) AS value FROM audit_logs")["value"]
    submission_id = None
    grade_id = None
    try:
        submission_id = SubmissionDAO.submit(assignment["assignment_id"], student,
                                             "My answer for the test")
        submission = SubmissionDAO.get_by_id(submission_id)
        check("Submit: submission is saved", submission is not None)
        check("Late flag matches the due date",
              submission["is_late"] == (submission["submitted_at"] > assignment["due_date"]))
        check("Student sees the submission in the list",
              any(s["submission_id"] == submission_id for s in SubmissionDAO.get_by_student(student)))
        check("Lecturer sees the submission",
              any(s["submission_id"] == submission_id
                  for s in SubmissionDAO.get_by_assignment(assignment["assignment_id"])))
        expect_error("Submitting twice is refused", SubmissionDAO.submit,
                     assignment["assignment_id"], student, "Again", contains="already submitted")
        expect_error("Submitting for a course you are not in is refused", SubmissionDAO.submit,
                     assignment["assignment_id"], user_id("lamin.samura"), "No",
                     contains="not actively enrolled")
        check("Update answer before grading works",
              SubmissionDAO.update_answer(submission_id, "My improved answer") == 1)

        GradeDAO.record(submission_id, lecturer, 15, "Test feedback")
        grade = GradeDAO.get_by_submission(submission_id)
        grade_id = grade["grade_id"]
        check("Grade: score is saved", grade["score"] == Decimal("15.00"))
        check("Update answer after grading is blocked",
              SubmissionDAO.update_answer(submission_id, "Too late") == 0)
        GradeDAO.record(submission_id, lecturer, 17, "Changed after review")
        check("Grade can be changed",
              GradeDAO.get_by_submission(submission_id)["score"] == Decimal("17.00"))
        expect_error("Score above the maximum is refused", GradeDAO.record,
                     submission_id, lecturer, 25, "Too high", contains="must be between")
        expect_error("The wrong lecturer cannot grade", GradeDAO.record,
                     submission_id, other_lecturer, 10, "No", contains="does not teach")
        expect_error("A graded submission cannot be deleted", SubmissionDAO.delete,
                     submission_id, contains="linked")
        actions = [row["action"] for row in ReportDAO.audit_log(10) if row["log_id"] > max_log]
        check("Audit log recorded the grade (INSERT then UPDATE)",
              "INSERT" in actions and "UPDATE" in actions)
    finally:
        if grade_id is not None:
            GradeDAO.delete(grade_id)
        if submission_id is not None:
            SubmissionDAO.delete(submission_id)
        execute("DELETE FROM audit_logs WHERE log_id > %s", (max_log,))
    check("Clean-up: submission removed", SubmissionDAO.get_by_id(submission_id) is None)


# ---------------------------------------------------------------------
# 7. Reports (views and functions)
# ---------------------------------------------------------------------
def test_reports():
    print("\n--- Reports (views and functions) ---")
    fatmata = user_id("fatmata.sesay")
    check("Transcript of Fatmata has 5 graded items", len(ReportDAO.transcript(fatmata)) == 5)
    check("Average percentage of Fatmata is 89.93",
          ReportDAO.student_average(fatmata) == Decimal("89.93"))
    check("GPA of Fatmata is 4.00", ReportDAO.student_gpa(fatmata) == Decimal("4.00"))
    check("Student with no grades has no GPA", ReportDAO.student_gpa(user_id("lamin.samura")) is None)
    check("Letter grade of 85 is A", ReportDAO.letter_grade(85) == "A")
    check("Lecturer workload has 4 lecturers", len(ReportDAO.lecturer_workload()) == 4)
    check("Course performance has 9 courses", len(ReportDAO.course_performance()) == 9)
    check("5 submissions are waiting for a grade", len(ReportDAO.pending_submissions()) == 5)
    check("3 of them are for Joseph Davies",
          len(ReportDAO.pending_submissions(user_id("joseph.davies"))) == 3)
    check("Course lookup by code works",
          CourseDAO.get_by_code("DCOMP114")["title"] == "Database Systems")


def main():
    try:
        test_connection()
    except DatabaseError as error:
        print(f"\nCould not run the tests: {error}")
        sys.exit(1)

    test_login()
    test_departments()
    test_students()
    test_enrolments()
    test_submit_and_grade()
    test_reports()

    passed = sum(results)
    print(f"\n{passed} of {len(results)} checks passed.")
    sys.exit(0 if passed == len(results) else 1)


if __name__ == "__main__":
    main()
