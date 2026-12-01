# PyQt6 Integration Notes

**Project:** Student Learning Portal System (DCOMP 114 Database Systems + PROG211 OOP 1)
**Group:** Mohamed Sheriff Kabia, Alfred Vandi, Haja Amie Sombie

These notes explain how the PyQt6 application (OOP 1) uses the PostgreSQL database (Database Systems) through the Python files in the `python` folder.

## 1. How the parts fit together

```
PyQt6 screen  ->  dao.py (data access classes)  ->  db.py (connection)  ->  PostgreSQL
```

- **PyQt6 screens** show forms, tables and buttons. They never contain SQL.
- **`dao.py`** has one class for each table or report (`StudentDAO`, `CourseDAO`, `GradeDAO` and so on). Each method does one job, such as `StudentDAO.create(...)`.
- **`db.py`** opens the connection, runs the statement, saves or cancels the transaction, and closes the connection.
- **PostgreSQL** keeps the data and enforces the rules (constraints, procedures, triggers).

If the database refuses something, `db.py` raises a `DatabaseError` with a short message. The screen shows that message in a message box.

## 2. Setup steps

1. Install Python 3.10 or newer, and PostgreSQL 18 with pgAdmin.
2. Run the database scripts `00` to `07` in pgAdmin, in order.
3. Open a terminal in the `python` folder and install the libraries:
   ```
   pip install -r requirements.txt
   ```
4. Copy `.env.example` to a new file named `.env` and write your own settings, especially `DB_PASSWORD`. The `.env` file is in `.gitignore`, so it is never uploaded to GitHub.
5. Test the connection and the methods:
   ```
   python test_db.py
   ```
   Every line should say `[PASS]`. The test removes everything it creates.

## 3. Screens and the methods they call

### Login screen
| On the screen | Calls |
|---|---|
| Username and password fields, **Login** button | `UserDAO.authenticate(username, password)` |

It returns the user as a dictionary with a `role` (`student`, `lecturer` or `admin`), or `None` if the login is wrong. Use the role to open the right dashboard. The password is checked inside PostgreSQL and the hash never comes to Python.

### Student screens
| On the screen | Calls |
|---|---|
| "My courses" table | `CourseDAO.get_for_student(student_id)` |
| Materials table (after choosing a course) | `MaterialDAO.get_by_course(course_id)` |
| "My assignments" table with status and score | `AssignmentDAO.get_for_student(student_id)` |
| Answer form and **Submit** button | `SubmissionDAO.submit(assignment_id, student_id, answer_text)` |
| **Edit answer** button (only before it is graded) | `SubmissionDAO.update_answer(submission_id, new_text)` |
| "My results" table | `ReportDAO.transcript(student_id)` |
| GPA and average labels | `ReportDAO.student_gpa(student_id)`, `ReportDAO.student_average(student_id)` |

### Lecturer screens
| On the screen | Calls |
|---|---|
| "My courses" table | `CourseDAO.get_by_lecturer(lecturer_id)` |
| Class list of a course | `EnrolmentDAO.get_by_course(course_id)` |
| Materials: add, edit, delete buttons | `MaterialDAO.create`, `MaterialDAO.update`, `MaterialDAO.delete` |
| Assignments: add, edit, delete buttons | `AssignmentDAO.create`, `AssignmentDAO.update`, `AssignmentDAO.delete` |
| Submissions table of one assignment | `SubmissionDAO.get_by_assignment(assignment_id)` |
| "Waiting to be marked" table | `ReportDAO.pending_submissions(lecturer_id)` |
| Score and feedback form, **Save grade** button | `GradeDAO.record(submission_id, lecturer_id, score, feedback)` |

### Admin screens
| On the screen | Calls |
|---|---|
| Students table with search box | `StudentDAO.get_all()`, `StudentDAO.search(text)` |
| Add or edit student form | `StudentDAO.create(...)`, `StudentDAO.update(...)` |
| Same for lecturers and admins | `LecturerDAO`, `AdminDAO` (same methods) |
| **Deactivate account** button | `UserDAO.set_active(user_id, False)` |
| **Reset password** button | `UserDAO.change_password(user_id, new_password)` |
| Departments table and form | `DepartmentDAO.get_all`, `create`, `update`, `delete` |
| Courses table and form | `CourseDAO.get_all`, `create`, `update`, `delete` |
| **Enrol student** button | `EnrolmentDAO.enrol(student_id, course_id)` |
| **Drop student** button | `EnrolmentDAO.drop(student_id, course_id)` |
| Reports page | `ReportDAO.course_performance()`, `ReportDAO.lecturer_workload()`, `ReportDAO.audit_log()` |

## 4. Code patterns for the screens

These are short examples of how a screen can call the methods. Change the names to match your own screens.

### Fill a table with the rows from a DAO method
Every read method returns a list of dictionaries, so one helper can fill any table.

```python
from PyQt6.QtCore import Qt
from PyQt6.QtWidgets import QTableWidgetItem

def fill_table(table, rows, columns, id_key=None):
    """columns is a list like [("student_number", "Student No."), ("last_name", "Last name")]"""
    table.setColumnCount(len(columns))
    table.setHorizontalHeaderLabels([label for _, label in columns])
    table.setRowCount(len(rows))
    for r, row in enumerate(rows):
        for c, (key, _) in enumerate(columns):
            value = row[key]
            item = QTableWidgetItem("" if value is None else str(value))
            if c == 0 and id_key:
                item.setData(Qt.ItemDataRole.UserRole, row[id_key])  # hidden ID for the row
            table.setItem(r, c, item)
    table.resizeColumnsToContents()
```

To get the ID of the selected row later:

```python
row = self.table.currentRow()
student_id = self.table.item(row, 0).data(Qt.ItemDataRole.UserRole)
```

### A button that saves, with error handling
Always catch `DatabaseError`. Rules such as "already enrolled" or "score too high" come back as a normal message.

```python
from PyQt6.QtWidgets import QMessageBox
from dao import StudentDAO
from db import DatabaseError

def on_add_clicked(self):
    try:
        StudentDAO.create(
            self.username_edit.text().strip(),
            self.email_edit.text().strip(),
            self.password_edit.text(),
            self.first_name_edit.text().strip(),
            self.last_name_edit.text().strip(),
            self.phone_edit.text().strip() or None,
            self.student_number_edit.text().strip(),
            self.department_combo.currentData(),
            self.year_spin.value(),
        )
    except DatabaseError as error:
        QMessageBox.warning(self, "Could not save", str(error))
        return
    QMessageBox.information(self, "Saved", "The student was added.")
    self.load_students()
```

### A drop-down filled from the database
```python
for department in DepartmentDAO.get_all():
    self.department_combo.addItem(department["department_name"], department["department_id"])

department_id = self.department_combo.currentData()
```

### Login
```python
def on_login_clicked(self):
    try:
        user = UserDAO.authenticate(self.username_edit.text().strip(), self.password_edit.text())
    except DatabaseError as error:
        QMessageBox.critical(self, "Database problem", str(error))
        return
    if user is None:
        QMessageBox.warning(self, "Login failed", "Wrong username or password.")
        return
    self.open_dashboard(user)   # choose the screen from user["role"]
```

## 5. Linking the DAO rows to the OOP 1 classes

The DAO methods return dictionaries, so they do not depend on the OOP 1 classes. When the OOP 1 classes are written, each class can build itself from a row. This also fits the "class method" requirement.

```python
from abc import ABC, abstractmethod

class User(ABC):
    def __init__(self, user_id, username, email, first_name, last_name, role, **extra):
        self.user_id = user_id
        self.username = username
        self._email = email
        self.first_name = first_name
        self.last_name = last_name
        self.role = role

    @property
    def email(self):
        return self._email

    @abstractmethod
    def get_dashboard(self):
        ...

class Student(User):
    def __init__(self, student_number=None, department_id=None, year_of_study=None, **fields):
        super().__init__(**fields)
        self.student_number = student_number
        self.department_id = department_id
        self.year_of_study = year_of_study

    @classmethod
    def from_row(cls, row):
        return cls(**row)

    def get_dashboard(self):
        return "student_dashboard"
```

`Student.from_row(StudentDAO.get_by_id(7))` gives a `Student` object. A small function can pick the right class from `user["role"]` after login (`Student`, `Lecturer` or `Admin`), which shows polymorphism. Keep the objects in a list or a dictionary (for example courses by `course_code`) for the data-structures part of OOP 1.

## 6. Rules to follow

- **No SQL in the screens.** Add a new method to `dao.py` if you need a new query.
- **Always use `%s` parameters** for values, never text joined together. This stops SQL injection.
- **Always catch `DatabaseError`** and show its message.
- **Enrol, submit and grade only through the DAO methods.** They call the stored procedures, so the database rules are checked every time.
- **Do not delete people who have records.** Use `UserDAO.set_active(user_id, False)` or `EnrolmentDAO.drop(...)`. The database refuses deletes that would remove history.
- **Never upload `.env`** to GitHub. Upload `.env.example` instead.
- Numbers such as scores come back as `Decimal`, and dates come back as `datetime`. Use `str()` or `.strftime("%d %b %Y")` to show them.

## 7. What the database does for the app

| Rule | Where it is enforced |
|---|---|
| A student cannot enrol twice or submit twice | `sp_enrol_student`, `sp_submit_assignment` and UNIQUE constraints |
| Only enrolled students can submit | `sp_submit_assignment` |
| A score cannot be above the maximum, and only the course lecturer can grade | `sp_record_grade` and `trg_grades_validate` |
| Late work is marked automatically | `trg_submissions_late` |
| Every grade change is recorded | `trg_grades_audit` writes to `audit_logs` |
| Passwords are stored as hashes | `crypt()` and `gen_salt('bf')` (pgcrypto) |
| Records with history cannot be deleted by mistake | `ON DELETE RESTRICT` foreign keys |

## 8. DPG alignment (for the OOP 1 report)

- The system uses open tools only: Python, PyQt6 and PostgreSQL.
- Passwords are hashed, and the app keeps only the personal data it needs (no home address or national ID).
- The database schema, scripts and code are documented and shared on GitHub, so others can reuse them.
- Messages from the database are written in plain words, so users understand what went wrong.
