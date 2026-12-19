SE 2230 Group Project: Online Multiple-Choice Test System
----------
Book project 9.9 - MySQL 8.0 - Python 3.10+ with Flask

Group members: Deniz Manav-22070001080 / Arda Durmaz-23070001009 / Dorukhan Evren-24070006096 / Eda Altuner-21070001002
----------
Structure
----------
```
project/
  README.md
  docs/
    report.pdf            final report
    er_diagram.png        ER diagram
  sql/
    01_schema.sql         databases, tables with all constraints, Phase 2 views, procedures, triggers
    02_data.sql           sample data (all main tables >= 20 rows, attempt_answer 305 rows) and the demo quiz
    03_queries.sql        15 numbered queries + relational algebra for queries 2, 5 and 7
    04_objects.sql        3 views, procedure, function, audit table, 2 triggers, bonus index with EXPLAIN
    05_roles.sql          roles mcq_student and mcq_instructor, demo users, application user mcq_app
  app/                    Flask application
```
----------
## 1. Build the database

In MySQL Workbench open and run each file in order (01 → 05)
----------
```
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_data.sql
mysql -u root -p < sql/03_queries.sql
mysql -u root -p < sql/04_objects.sql
mysql -u root -p < sql/05_roles.sql
```
----------

## 2. Run the application

----------
cd project\app
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy config.example.ini config.ini
----------

Edit config.ini: set password to the password of mcq_app (it is in sql/05_roles.sql) and set secret_key. Instead of the file you can set the environment variables MCQ_DB_PASSWORD and MCQ_SECRET_KEY. The password is read from this file, never from the source code. Then:

----------
python app.py
----------

Open http://127.0.0.1:5000. The application connects as mcq_app, never as root, and refuses to start if `user = root`.

If the connection fails with "Access denied for user 'mcq_app'@'localhost'", set host = localhost (not 127.0.0.1) in config.ini, or recreate the user for 127.0.0.1.

*Demo logins (password for every user: `Demo#2026`)

| Who | Email | Notes |
|---|---|---|
| Student Ada Aydin (S26001) | demo101@example.invalid | enrolled in DB201; can take the DB201 demo quiz |
| Student Deniz Bayar (S26004) | demo104@example.invalid | also enrolled in DB201 |
| Instructor Ada Acar | demo001@example.invalid | teaches DB201 and DB301 |

Other students in DB201: demo120, demo125, demo128. Each student can attempt a test once.
