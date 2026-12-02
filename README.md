# Student Learning Portal System: PostgreSQL Database

- **Module:** DCOMP 114 Database Systems, Limkokwing University of Creative Technology, Sierra Leone
- **Project:** Group project, PostgreSQL database for an OOP 1 full-stack application
- **Group:** Mohamed Sheriff Kabia, Alfred Vandi, Haja Amie Sombie

## 1. What this project is

This repository holds the PostgreSQL back end of the **Student Learning Portal System**. The portal is the system that our group chose for the OOP 1 project (PROG211). In OOP 1 we build the front end with Python and PyQt6. In Database Systems we build the database that stores the data. Together they make one full-stack application: **Python / PyQt6 + PostgreSQL**.

In the portal:

- **Students** see their courses, read materials, submit assignments and see their grades.
- **Lecturers** manage courses, post materials, set assignments and mark work.
- **Admins** manage users, departments, courses and enrolments.

The front end (OOP 1 project) is in a separate repository: [ link to be added ]

## 2. What is in the database

The database is called `learning_portal_db` and has 12 tables in Third Normal Form (3NF).

| Table | Purpose |
|---|---|
| `users` | Login details of every person, with a role (student, lecturer or admin) |
| `students`, `lecturers`, `admins` | Extra details for each role |
| `departments` | Groups students, lecturers and courses |
| `courses` | The subjects taught, each with one department and one lecturer |
| `enrolments` | Links students to courses |
| `materials` | Lessons and files of a course |
| `assignments` | Work set for a course, with a due date and a maximum score |
| `submissions` | A student's answer to an assignment |
| `grades` | The score and feedback for a submission |
| `audit_logs` | History of grade changes, written by a trigger |

The physical model (ERD) is in `docs/physical_model.png`.

## 3. Main features

- Primary keys, foreign keys, and `NOT NULL`, `UNIQUE`, `CHECK` and `DEFAULT` constraints
- Realistic sample data (names, +232 phone numbers, course codes)
- Passwords stored as hashes only (`pgcrypto`)
- **5 views:** student transcript, course roster, lecturer workload, pending submissions, course performance
- **13 indexes**, including one partial index
- **Functions:** letter grade, student average, student GPA, and lookup helpers
- **3 stored procedures:** `sp_enrol_student`, `sp_submit_assignment`, `sp_record_grade`
- **8 triggers:** automatic `updated_at`, role check, late flag, grade rules, audit log
- **Transactions:** `BEGIN`, `COMMIT`, `ROLLBACK` and `SAVEPOINT` demonstrations

## 4. Repository structure

```
database/
  00_create_database.sql         creates learning_portal_db
  01_create_tables.sql           tables, keys and constraints
  02_sample_data.sql             sample data
  03_queries.sql                 SQL queries used in the project
  04_views.sql                   views
  05_indexes.sql                 indexes
  06_functions_procedures.sql    functions and stored procedures
  07_triggers.sql                triggers
  08_transactions.sql            transaction demonstrations
  09_testing_results.md          database tests with expected results
python/
  db.py                          connection to PostgreSQL (psycopg2)
  dao.py                         data access classes (create, read, update, delete)
  test_db.py                     tests the connection and the data access classes
  requirements.txt               Python libraries
  .env.example                   template for the connection settings
docs/
  physical_model.png             physical model (ERD)
  pyqt6_integration_notes.md     how the PyQt6 screens use the database
README.md
```

## 5. How to set it up

You need **PostgreSQL 18**, **pgAdmin 4** and **Python 3.10 or newer**.

### Database

1. Open pgAdmin and connect to your PostgreSQL server.
2. Open a Query Tool on the default `postgres` database and run `database/00_create_database.sql`.
3. Refresh the databases, open a Query Tool on **`learning_portal_db`**, and run these files **in this order**:
   `01_create_tables.sql`, `02_sample_data.sql`, `04_views.sql`, `05_indexes.sql`, `06_functions_procedures.sql`, `07_triggers.sql`.
4. `03_queries.sql` and `08_transactions.sql` are demonstrations. Run them one query or one step at a time (highlight it and press F5).

Check the connection bar above the editor before you run a script. It must say `learning_portal_db`.

### Python

1. Open a terminal in the `python` folder and install the libraries:
   ```
   pip install -r requirements.txt
   ```
2. Copy `.env.example` to a new file named `.env` and write your own PostgreSQL password after `DB_PASSWORD=`. Never upload the `.env` file to GitHub.
3. Test the connection and the data access classes:
   ```
   python test_db.py
   ```
   Every line should say `[PASS]`. The test removes everything it creates.

## 6. Demo logins (sample data only)

| Role | Example username | Password |
|---|---|---|
| Student | `fatmata.sesay` | `Student@123` |
| Lecturer | `joseph.davies` | `Lecturer@123` |
| Admin | `mabinty.jalloh` | `Admin@123` |

These accounts exist only in the sample data. The passwords are stored as hashes in the database.

## 7. How the database supports the OOP 1 application

- The PyQt6 screens never contain SQL. They call the data access classes in `python/dao.py`.
- `db.py` reads the connection settings from `.env`, runs every action in a transaction and turns database errors into short messages that the screens can show.
- Enrolling, submitting and grading go through the stored procedures, so the database rules are always checked.
- Every table matches one OOP 1 class: `User` is the base class, with `Student`, `Lecturer` and `Admin` as subclasses.
- All values are sent as parameters, which protects the application against SQL injection.
- See `docs/pyqt6_integration_notes.md` for the screen-by-screen list of methods.

## 8. Testing

`database/09_testing_results.md` has 30 tests for the views, indexes, functions, stored procedures, triggers and transactions, each with the statement to run and the expected result. `python/test_db.py` runs 56 checks on the Python side.

## 9. Notes

- The database was developed and tested on PostgreSQL 18 on Windows.
- If you run `02_sample_data.sql` again after the triggers exist, run `TRUNCATE audit_logs RESTART IDENTITY;` afterwards to clear the audit log.
