# Database Testing Results

**Project:** Student Learning Portal System (DCOMP 114 Database Systems + PROG211 OOP 1)
**Database:** `learning_portal_db` on PostgreSQL 18
**Group:** Mohamed Sheriff Kabia, Alfred Vandi, Haja Amie Sombie

## How to use this file

1. Run the scripts `00` to `07` in order, then come back here.
2. Run the tests **in the order shown**. Some tests add a row and then remove it again in a clean-up step, so the sample data is the same at the end.
3. Run one statement at a time (highlight it and press F5).
4. Compare what pgAdmin shows with **Expected**, then tick **Pass** or **Fail** and note the screenshot name. The expected values were worked out from the sample data in `02_sample_data.sql`.
5. For a test that must give an error, the error message is the expected result. The exact numbers in a message can differ a little, but the start of the message should match.
6. Test 14 depends on today's date, because Assignment 3 is due on 18 December 2026. Run the tests before that date.
7. Test 26 expects an empty audit log at the start. Check with `SELECT COUNT(*) FROM audit_logs;` before Test 10. If it is not 0, run `TRUNCATE audit_logs RESTART IDENTITY;` first.

---

## Part 1: Views

### Test 1: v_student_transcript
**Checks:** the transcript shows every graded item of one student with percentage and letter grade.

```sql
SELECT student_number, course_code, assignment_title, score, max_score, percentage, letter_grade
FROM v_student_transcript
WHERE student_number = 'STU-2026-001'
ORDER BY course_code, assignment_title;
```

**Expected:** 5 rows.

| course_code | assignment_title | score | max_score | percentage | letter_grade |
|---|---|---|---|---|---|
| DCOMP114 | Assignment 1: ERD and Normalisation | 18.00 | 20.00 | 90.00 | A |
| DCOMP114 | Assignment 2: SQL Queries | 19.00 | 20.00 | 95.00 | A |
| MATH102 | Matrix Operations Worksheet | 13.00 | 15.00 | 86.67 | A |
| PROG101 | Lab 1: Variables and Loops | 9.00 | 10.00 | 90.00 | A |
| PROG211 | Assignment 1: Classes and Objects | 22.00 | 25.00 | 88.00 | A |

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 2: v_course_roster
**Checks:** the roster lists the students of one course.

```sql
SELECT student_number, student_name, enrolment_status
FROM v_course_roster
WHERE course_code = 'DCOMP114'
ORDER BY student_name;
```

**Expected:** 6 rows, all active: Abdul Conteh, Aminata Bangura, Fatmata Sesay, Ibrahim Turay, Isatu Mansaray, Mariama Koroma.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 3: v_lecturer_workload
**Checks:** courses, active students, assignments and submissions still to grade for each lecturer.

```sql
SELECT lecturer_name, courses, active_enrolments, assignments, submissions_to_grade
FROM v_lecturer_workload
ORDER BY lecturer_name;
```

**Expected:** 4 rows.

| lecturer_name | courses | active_enrolments | assignments | submissions_to_grade |
|---|---|---|---|---|
| Emmanuel Cole | 3 | 11 | 3 | 2 |
| Hannah Thomas | 2 | 5 | 2 | 0 |
| Isata Kallon | 3 | 11 | 5 | 0 |
| Joseph Davies | 2 | 8 | 3 | 3 |

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 4: v_pending_submissions
**Checks:** submissions with no grade yet.

```sql
SELECT course_code, assignment_title, student_name, is_late
FROM v_pending_submissions
ORDER BY course_code, assignment_title, student_name;
```

**Expected:** 5 rows.

| course_code | assignment_title | student_name | is_late |
|---|---|---|---|
| DCOMP204 | Landing Page Design | Hawa Kanu | false |
| DCOMP204 | Landing Page Design | Kadiatu Swaray | true |
| PROG211 | Assignment 2: Inheritance and Polymorphism | Abdul Conteh | false |
| PROG211 | Assignment 2: Inheritance and Polymorphism | Aminata Bangura | true |
| PROG211 | Assignment 2: Inheritance and Polymorphism | Fatmata Sesay | false |

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 5: v_course_performance
**Checks:** the average result for each course.

```sql
SELECT course_code, graded_items, average_percentage
FROM v_course_performance
ORDER BY course_code;
```

**Expected:** 9 rows.

| course_code | graded_items | average_percentage |
|---|---|---|
| BUS101 | 2 | 80.00 |
| CYB101 | 4 | 76.25 |
| DCOMP114 | 8 | 80.00 |
| DCOMP204 | 2 | 80.00 |
| MATH102 | 2 | 90.00 |
| NET101 | 3 | 73.33 |
| PROG101 | 4 | 80.00 |
| PROG211 | 4 | 81.00 |
| SWE201 | 3 | 81.11 |

Result: [ ] Pass  [ ] Fail  Screenshot: ______

---

## Part 2: Indexes

### Test 6: the indexes exist
```sql
SELECT COUNT(*) AS project_indexes
FROM pg_indexes
WHERE schemaname = 'public' AND indexname LIKE 'idx\_%';
```

**Expected:** 13

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 7: PostgreSQL uses an index
Run these lines one at a time.

```sql
ANALYZE;
SET enable_seqscan = off;
EXPLAIN SELECT * FROM users WHERE last_name = 'Sesay';
RESET enable_seqscan;
```

**Expected:** the plan mentions `idx_users_last_name` (Index Scan or Bitmap Index Scan). Without the `SET` line, PostgreSQL may choose a Seq Scan, because the table has only 18 rows. That is normal.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

---

## Part 3: Functions

### Test 8: fn_letter_grade
```sql
SELECT fn_letter_grade(85)    AS g85,
       fn_letter_grade(72.5)  AS g72,
       fn_letter_grade(65)    AS g65,
       fn_letter_grade(55)    AS g55,
       fn_letter_grade(49.99) AS g49,
       fn_letter_grade(NULL)  AS g_null;
```

**Expected:** A, B, C, D, F, and an empty (NULL) value for the last one.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 9: fn_student_average and fn_student_gpa
```sql
SELECT u.username,
       fn_student_average(u.user_id) AS average_percentage,
       fn_student_gpa(u.user_id)     AS gpa
FROM users u
WHERE u.username IN ('fatmata.sesay', 'abdul.conteh', 'ibrahim.turay', 'alhaji.bah', 'lamin.samura')
ORDER BY u.username;
```

**Expected:** 5 rows.

| username | average_percentage | gpa |
|---|---|---|
| abdul.conteh | 79.00 | 3.73 |
| alhaji.bah | 68.67 | 2.67 |
| fatmata.sesay | 89.93 | 4.00 |
| ibrahim.turay | 72.50 | 3.00 |
| lamin.samura | NULL | NULL |

`lamin.samura` has no graded work, so both values are NULL.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

---

## Part 4: Stored procedures

### Test 10: sp_enrol_student works
```sql
CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('BIS201'));

SELECT c.course_code, e.status
FROM enrolments e
JOIN courses c ON c.course_id = e.course_id
WHERE e.student_id = fn_user_id('lamin.samura')
ORDER BY c.course_code;
```

**Expected:** 2 rows: BIS201 active, BUS101 active.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 11: enrolling twice is refused
```sql
CALL sp_enrol_student(fn_user_id('lamin.samura'), fn_course_id('BIS201'));
```

**Expected error:** `Student 18 is already enrolled in course ...`

Clean-up:
```sql
DELETE FROM enrolments
WHERE student_id = fn_user_id('lamin.samura') AND course_id = fn_course_id('BIS201');
```
Expected: DELETE 1

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 12: a course that does not exist
```sql
CALL sp_enrol_student(fn_user_id('lamin.samura'), 9999);
```

**Expected error:** `Course 9999 does not exist`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 13: a dropped enrolment is made active again
Ibrahim Turay dropped MATH102 in the sample data.

```sql
CALL sp_enrol_student(fn_user_id('ibrahim.turay'), fn_course_id('MATH102'));

SELECT status FROM enrolments
WHERE student_id = fn_user_id('ibrahim.turay') AND course_id = fn_course_id('MATH102');
```

**Expected:** active

Clean-up:
```sql
UPDATE enrolments SET status = 'dropped'
WHERE student_id = fn_user_id('ibrahim.turay') AND course_id = fn_course_id('MATH102');
```
Expected: UPDATE 1

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 14: sp_submit_assignment works
Isatu Mansaray is enrolled in DCOMP114 and has no submissions there.

```sql
CALL sp_submit_assignment(fn_assignment_id('Assignment 3: Triggers and Procedures'),
                          fn_user_id('isatu.mansaray'), 'My answer for assignment 3');
CALL sp_submit_assignment(fn_assignment_id('Assignment 2: SQL Queries'),
                          fn_user_id('isatu.mansaray'), 'My late answer for assignment 2');

SELECT a.title, s.is_late
FROM submissions s
JOIN assignments a ON a.assignment_id = s.assignment_id
WHERE s.student_id = fn_user_id('isatu.mansaray') AND a.course_id = fn_course_id('DCOMP114')
ORDER BY a.title;
```

**Expected:** 2 rows. Assignment 2: SQL Queries is late (true). Assignment 3: Triggers and Procedures is not late (false).

Clean-up:
```sql
DELETE FROM submissions
WHERE student_id = fn_user_id('isatu.mansaray')
  AND assignment_id IN (fn_assignment_id('Assignment 3: Triggers and Procedures'),
                        fn_assignment_id('Assignment 2: SQL Queries'));
```
Expected: DELETE 2

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 15: submitting for a course you are not enrolled in
Lamin Samura only takes BUS101.

```sql
CALL sp_submit_assignment(fn_assignment_id('Assignment 3: Triggers and Procedures'),
                          fn_user_id('lamin.samura'), 'Should not work');
```

**Expected error:** `Student 18 is not actively enrolled in the course of assignment ...`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 16: submitting twice is refused
```sql
CALL sp_submit_assignment(fn_assignment_id('Assignment 2: SQL Queries'),
                          fn_user_id('fatmata.sesay'), 'Second try');
```

**Expected error:** `Student 7 has already submitted assignment ...`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 17: sp_record_grade works
```sql
CALL sp_record_grade(fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism'),
                     fn_user_id('joseph.davies'), 23, 'Good work');

SELECT score, feedback FROM grades
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism');

SELECT COUNT(*) AS pending FROM v_pending_submissions;
```

**Expected:** score 23.00 with feedback "Good work", and pending = 4 (it was 5).

Clean-up:
```sql
DELETE FROM grades
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism');
```
Expected: DELETE 1

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 18: the wrong lecturer cannot grade
Hannah Thomas teaches Business, not PROG211.

```sql
CALL sp_record_grade(fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism'),
                     fn_user_id('hannah.thomas'), 20, 'Not allowed');
```

**Expected error:** `Lecturer 6 does not teach the course of this submission`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 19: a score above the maximum is refused
```sql
CALL sp_record_grade(fn_submission_id('fatmata.sesay', 'Assignment 2: Inheritance and Polymorphism'),
                     fn_user_id('joseph.davies'), 30, 'Too high');
```

**Expected error:** `Score 30 must be between 0 and 25.00`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

---

## Part 5: Triggers

### Test 20: updated_at is set automatically
```sql
UPDATE users SET phone = '+23276528191' WHERE username = 'lamin.samura';

SELECT updated_at > created_at AS updated_at_changed
FROM users WHERE username = 'lamin.samura';
```

**Expected:** true

Clean-up:
```sql
UPDATE users SET phone = '+23276528190' WHERE username = 'lamin.samura';
```
Expected: UPDATE 1

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 21: the late flag is set by the trigger
The insert says `is_late = false`, but the submission time is after the due date, so the trigger must change it.

```sql
INSERT INTO submissions (assignment_id, student_id, answer_text, submitted_at, is_late)
VALUES (fn_assignment_id('Assignment 2: SQL Queries'), fn_user_id('isatu.mansaray'),
        'Direct insert', '2026-11-20 10:00', false);

SELECT is_late FROM submissions
WHERE student_id = fn_user_id('isatu.mansaray')
  AND assignment_id = fn_assignment_id('Assignment 2: SQL Queries');
```

**Expected:** true

Clean-up:
```sql
DELETE FROM submissions
WHERE student_id = fn_user_id('isatu.mansaray')
  AND assignment_id = fn_assignment_id('Assignment 2: SQL Queries');
```
Expected: DELETE 1

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 22: the score limit trigger
Assignment 1 of DCOMP114 has a maximum score of 20.

```sql
UPDATE grades SET score = 25
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');
```

**Expected error:** `Score 25.00 is higher than the maximum score 20.00 for this assignment`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 23: only the lecturer of the course can be the grader
```sql
UPDATE grades SET graded_by = fn_user_id('hannah.thomas')
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');
```

**Expected error:** `Lecturer 6 does not teach the course of this submission`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 24: the role trigger
Joseph Davies is a lecturer, so he cannot be added to the students table.

```sql
INSERT INTO students (user_id, student_number, department_id)
VALUES (fn_user_id('joseph.davies'), 'STU-2026-099',
        (SELECT department_id FROM departments WHERE department_name = 'Software Engineering'));
```

**Expected error:** `User 3 has role lecturer, but table students needs role student`

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 25: the audit trigger
```sql
UPDATE grades SET score = 17
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');

SELECT table_name, action,
       old_value::jsonb ->> 'score' AS old_score,
       new_value::jsonb ->> 'score' AS new_score
FROM audit_logs
ORDER BY log_id DESC
LIMIT 1;
```

**Expected:** grades | UPDATE | 18.00 | 17.00

Clean-up (this also adds one more audit row):
```sql
UPDATE grades SET score = 18
WHERE submission_id = fn_submission_id('fatmata.sesay', 'Assignment 1: ERD and Normalisation');
```
Expected: UPDATE 1

Result: [ ] Pass  [ ] Fail  Screenshot: ______

### Test 26: the full audit history
```sql
SELECT log_id, table_name, action FROM audit_logs ORDER BY log_id;
```

**Expected:** 4 rows if you ran the tests in this order and nothing else changed a grade: INSERT (Test 17), DELETE (Test 17 clean-up), UPDATE (Test 25), UPDATE (Test 25 clean-up). Failed statements (Tests 22 and 23) leave no rows, because the trigger cancelled them.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

---

## Part 6: Transactions

Open `08_transactions.sql` and run it step by step.

| Demo | What it shows | Expected result |
|---|---|---|
| 1 (COMMIT) | Two enrolments are saved together | Step 1.3 shows 3 rows: BIS201, BUS101, DCOMP204 |
| 2 (ROLLBACK) | A grade is changed and the change is cancelled | Score is 10.00 inside the transaction and 18.00 after ROLLBACK |
| 3 (failure) | The third grade fails, so the first two are not kept | Step 3.4 gives `Score 30 must be between 0 and 25.00`. After ROLLBACK, 3 submissions are still pending |
| 4 (SAVEPOINT) | Only the second enrolment is cancelled | Step 4.5 shows 2 rows: BIS201 and BUS101 |

Final check at the end of the file: enrolments 36, grades 32, submissions 37.

Result: [ ] Pass  [ ] Fail  Screenshot: ______

---

## After testing

The tests change the audit log, so clear it before the presentation if you want it empty:

```sql
TRUNCATE audit_logs RESTART IDENTITY;
```

## Summary

| Part | Tests | Passed |
|---|---|---|
| Views | 1 to 5 | ____ / 5 |
| Indexes | 6 to 7 | ____ / 2 |
| Functions | 8 to 9 | ____ / 2 |
| Stored procedures | 10 to 19 | ____ / 10 |
| Triggers | 20 to 26 | ____ / 7 |
| Transactions | Demos 1 to 4 | ____ / 4 |
| **Total** | | ____ / 30 |
